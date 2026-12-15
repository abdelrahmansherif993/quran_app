import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show immutable;

import '../core/constants.dart';
import '../data/models/ayah.dart';
import '../providers/core_providers.dart';

@immutable
class ReaderState {
  const ReaderState({
    required this.currentPage,
    this.selectedAyah,
    this.chromeVisible = true,
  });

  final int currentPage;

  /// The verse the user tapped, highlighted on the page.
  final Ayah? selectedAyah;
  final bool chromeVisible;

  ReaderState copyWith({
    int? currentPage,
    Ayah? selectedAyah,
    bool clearSelection = false,
    bool? chromeVisible,
  }) => ReaderState(
    currentPage: currentPage ?? this.currentPage,
    selectedAyah: clearSelection ? null : (selectedAyah ?? this.selectedAyah),
    chromeVisible: chromeVisible ?? this.chromeVisible,
  );
}

class ReaderViewModel extends Notifier<ReaderState> {
  @override
  ReaderState build() => ReaderState(
    currentPage: ref.read(settingsRepositoryProvider).lastReadPage,
  );

  /// Called when the user swipes to a page.
  void onPageChanged(int page) {
    if (page == state.currentPage) return;
    state = state.copyWith(currentPage: page, clearSelection: true);
    ref.read(settingsRepositoryProvider).saveLastReadPage(page);
  }

  /// Requests a jump to [page] (from the index, bookmarks or search).
  void goToPage(int page, {Ayah? highlight}) {
    final target = page.clamp(1, AppConstants.totalPages);
    state = ReaderState(
      currentPage: target,
      selectedAyah: highlight,
      chromeVisible: state.chromeVisible,
    );
    ref.read(settingsRepositoryProvider).saveLastReadPage(target);
  }

  void selectAyah(Ayah? ayah) => state = ayah == null
      ? state.copyWith(clearSelection: true)
      : state.copyWith(selectedAyah: ayah);

  void toggleChrome() =>
      state = state.copyWith(chromeVisible: !state.chromeVisible);
}

final readerViewModelProvider = NotifierProvider<ReaderViewModel, ReaderState>(
  ReaderViewModel.new,
);

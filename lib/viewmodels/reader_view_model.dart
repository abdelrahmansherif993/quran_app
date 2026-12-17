import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show immutable;

import '../core/constants.dart';
import '../data/models/verse_ref.dart';
import '../providers/core_providers.dart';

@immutable
class ReaderState {
  const ReaderState({
    required this.currentPage,
    this.selectedVerse,
    this.selectedWord,
  });

  final int currentPage;

  /// The verse the user pressed, highlighted on the page.
  final VerseRef? selectedVerse;

  /// The word the user pressed, highlighted on the page.
  final WordRef? selectedWord;
}

class ReaderViewModel extends Notifier<ReaderState> {
  @override
  ReaderState build() => ReaderState(
    currentPage: ref.read(settingsRepositoryProvider).lastReadPage,
  );

  void _save(int page) {
    ref.read(settingsRepositoryProvider).saveLastReadPage(page);
    ref.read(homeScreenWidgetProvider).showPage(page);
  }

  /// Follows pages turned on the home screen widget (at launch and each time
  /// the app comes back), otherwise keeps the widget on the app's page.
  Future<void> syncWithHomeWidget() async {
    final settings = ref.read(settingsRepositoryProvider);
    final moved = await ref.read(homeScreenWidgetProvider).pageMovedOnWidget();
    if (!ref.mounted) return;
    if (moved != null && moved.movedAt > settings.widgetSeenMove) {
      await settings.saveWidgetSeenMove(moved.movedAt);
      if (!ref.mounted) return;
      goToPage(moved.page);
    } else {
      ref.read(homeScreenWidgetProvider).showPage(state.currentPage);
    }
  }

  /// Called when the visible page changes (swipe or scroll).
  void onPageChanged(int page) {
    if (page == state.currentPage) return;
    state = ReaderState(
      currentPage: page,
      selectedVerse: state.selectedVerse,
      selectedWord: state.selectedWord,
    );
    _save(page);
  }

  /// Requests a jump to [page] (from the index or bookmarks).
  void goToPage(int page) {
    final target = page.clamp(1, AppConstants.totalPages);
    state = ReaderState(currentPage: target);
    _save(target);
  }

  /// Opens the next / previous surah (used in large-text mode).
  void goToSurah(int surahNumber) {
    final repo = ref.read(quranRepositoryProvider);
    final n = surahNumber.clamp(1, AppConstants.totalSurahs);
    goToPage(repo.surah(n).startPage);
  }

  void selectVerse(VerseRef? verse) =>
      state = ReaderState(currentPage: state.currentPage, selectedVerse: verse);

  void selectWord(WordRef? word) =>
      state = ReaderState(currentPage: state.currentPage, selectedWord: word);
}

final readerViewModelProvider = NotifierProvider<ReaderViewModel, ReaderState>(
  ReaderViewModel.new,
);

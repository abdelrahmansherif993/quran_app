import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show immutable;

import '../core/constants.dart';
import '../data/models/verse_ref.dart';
import '../providers/core_providers.dart';

@immutable
class ReaderState {
  const ReaderState({
    required this.currentPage,
    required this.verse,
    this.jumps = 0,
    this.selectedVerse,
    this.selectedWord,
  });

  final int currentPage;

  /// The verse at the top in large-text mode (always on [currentPage]).
  final VerseRef verse;

  /// Goes up each time the reader is asked to open somewhere (index,
  /// bookmark, wird ...), and not when the user turns pages or scrolls.
  final int jumps;

  /// The verse the user pressed, highlighted on the page.
  final VerseRef? selectedVerse;

  /// The word the user pressed, highlighted on the page.
  final WordRef? selectedWord;
}

class ReaderViewModel extends Notifier<ReaderState> {
  @override
  ReaderState build() {
    final settings = ref.read(settingsRepositoryProvider);
    final repo = ref.read(quranRepositoryProvider);
    final page = settings.lastReadPage;
    final saved = settings.lastReadVerse;
    return ReaderState(
      currentPage: page,
      verse: saved != null && repo.contains(saved) && repo.pageOf(saved) == page
          ? saved
          : repo.firstVerseOnPage(page),
    );
  }

  void _save({required bool pageChanged}) {
    ref
        .read(settingsRepositoryProvider)
        .saveLastRead(state.currentPage, state.verse);
    if (pageChanged) {
      ref.read(homeScreenWidgetProvider).showPage(state.currentPage);
    }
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

  /// Called when the user turns a mushaf page.
  void onPageChanged(int page) {
    if (page == state.currentPage) return;
    _showing(ref.read(quranRepositoryProvider).firstVerseOnPage(page));
  }

  /// Called while scrolling in large-text mode: [verse] is now at the top.
  void onVerseShown(VerseRef verse) {
    if (verse != state.verse) _showing(verse);
  }

  void _showing(VerseRef verse) {
    final page = ref.read(quranRepositoryProvider).pageOf(verse);
    final pageChanged = page != state.currentPage;
    state = ReaderState(
      currentPage: page,
      verse: verse,
      jumps: state.jumps,
      selectedVerse: pageChanged ? null : state.selectedVerse,
      selectedWord: pageChanged ? null : state.selectedWord,
    );
    _save(pageChanged: pageChanged);
  }

  /// Opens [page] (from a juz, a bookmark, the wird or the widget).
  void goToPage(int page) => _open(
    ref
        .read(quranRepositoryProvider)
        .firstVerseOnPage(page.clamp(1, AppConstants.totalPages)),
  );

  /// Opens a surah at its first verse, even when it starts mid-page.
  void goToSurah(int surahNumber) =>
      _open(VerseRef(surahNumber.clamp(1, AppConstants.totalSurahs), 1));

  /// Opens the page of [verse] and marks it, or only its [word], until the
  /// reader turns the page.
  void goToVerse(VerseRef verse, {int? word}) =>
      _open(verse, word: word, mark: true);

  void _open(VerseRef verse, {int? word, bool mark = false}) {
    state = ReaderState(
      currentPage: ref.read(quranRepositoryProvider).pageOf(verse),
      verse: verse,
      jumps: state.jumps + 1,
      selectedVerse: mark && word == null ? verse : null,
      selectedWord: mark && word != null ? WordRef(verse, word) : null,
    );
    _save(pageChanged: true);
  }

  void selectVerse(VerseRef? verse) => _select(verse: verse);

  void selectWord(WordRef? word) => _select(word: word);

  void _select({VerseRef? verse, WordRef? word}) => state = ReaderState(
    currentPage: state.currentPage,
    verse: state.verse,
    jumps: state.jumps,
    selectedVerse: verse,
    selectedWord: word,
  );
}

final readerViewModelProvider = NotifierProvider<ReaderViewModel, ReaderState>(
  ReaderViewModel.new,
);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/verse_ref.dart';
import '../../../providers/core_providers.dart';
import '../../../viewmodels/reader_view_model.dart';
import '../../../viewmodels/settings_view_model.dart';
import 'library_theme.dart';
import 'word_finder.dart';

/// One surah as a scrolling list with an adjustable text size
/// (rendered by qcf_quran_lite's QuranSurahListView).
class LargeTextView extends ConsumerStatefulWidget {
  const LargeTextView({super.key, required this.onPress});
  final QuranPress onPress;

  @override
  ConsumerState<LargeTextView> createState() => _LargeTextViewState();
}

class _LargeTextViewState extends ConsumerState<LargeTextView> {
  final _positions = ItemPositionsListener.create();
  final _scroller = ItemScrollController();

  /// The surah on screen, and the verse to open it at.
  late VerseRef _start;

  @override
  void initState() {
    super.initState();
    _start = _startFor(ref.read(readerViewModelProvider).currentPage);
    _positions.itemPositions.addListener(_onScroll);
  }

  @override
  void dispose() {
    _positions.itemPositions.removeListener(_onScroll);
    super.dispose();
  }

  VerseRef _startFor(int page) =>
      ref.read(quranRepositoryProvider).firstVerseOnPage(page);

  /// Keeps the current page (and last-read position) in sync while scrolling.
  void _onScroll() {
    final visible = _positions.itemPositions.value.where(
      (p) => p.itemTrailingEdge > 0.1 && p.index > 0,
    );
    if (visible.isEmpty) return;
    final verse = visible.map((p) => p.index).reduce((a, b) => a < b ? a : b);
    final page = ref
        .read(quranRepositoryProvider)
        .pageOf(VerseRef(_start.surah, verse));
    ref.read(readerViewModelProvider.notifier).onPageChanged(page);
  }

  void _openSurah(int surah) {
    if (surah < 1 || surah > AppConstants.totalSurahs) return;
    ref.read(readerViewModelProvider.notifier).goToSurah(surah);
  }

  @override
  Widget build(BuildContext context) {
    // A jump from the index / bookmarks opens the surah of that page.
    ref.listen(readerViewModelProvider.select((s) => s.currentPage), (_, page) {
      final repo = ref.read(quranRepositoryProvider);
      final onPage = repo.surahsOnPage(page).map((s) => s.number);
      if (onPage.contains(_start.surah)) return; // still inside this surah
      setState(() => _start = _startFor(page));
    });

    final palette = context.palette;
    final settings = ref.watch(settingsViewModelProvider);
    final selected = ref.watch(
      readerViewModelProvider.select(
        (s) => s.selectedWord?.verse ?? s.selectedVerse,
      ),
    );
    final surah = _start.surah;

    return Column(
      children: [
        Expanded(
          child: LibraryTheme(
            isDark: palette.isDark,
            textColor: palette.text,
            child: QuranSurahListView(
              key: ValueKey(surah),
              surahNumber: surah,
              itemScrollController: _scroller,
              itemPositionsListener: _positions,
              initialScrollIndex: _start.verse == 1 ? 0 : _start.verse,
              fontSize: settings.fontSize,
              isDarkMode: palette.isDark,
              ayahStyle: palette.isHighContrast
                  ? QuranTextStyles.hafsStyle(
                      fontSize: settings.fontSize,
                      color: palette.text,
                      height: 1.8,
                    ).copyWith(fontWeight: FontWeight.w700)
                  : null,
              highlights: [
                if (selected != null && selected.surah == surah)
                  HighlightVerse(
                    surah: surah,
                    verseNumber: selected.verse,
                    page: ref.read(quranRepositoryProvider).pageOf(selected),
                    color: palette.accent,
                  ),
              ],
              onLongPress: (s, v, details) {
                final verse = VerseRef(s, v);
                widget.onPress(
                  verse,
                  wordIndexAt(
                    context,
                    details.globalPosition,
                    ref.read(quranRepositoryProvider).glyphWords(verse),
                  ),
                );
              },
              onAyahNumberTap: (s, v) => widget.onPress(VerseRef(s, v), null),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: surah > 1 ? () => _openSurah(surah - 1) : null,
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text(
                    'السورة السابقة',
                    style: TextStyle(fontSize: 18),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: surah < AppConstants.totalSurahs
                      ? () => _openSurah(surah + 1)
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text(
                    'السورة التالية',
                    style: TextStyle(fontSize: 18),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

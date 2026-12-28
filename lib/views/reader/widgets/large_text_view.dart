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
  late VerseRef _start = ref.read(readerViewModelProvider).verse;

  /// The verse just opened stays the current one until it leaves the screen
  /// (near the end of a surah it cannot be scrolled up to the top).
  late VerseRef? _opened = _start;

  @override
  void initState() {
    super.initState();
    _positions.itemPositions.addListener(_onScroll);
  }

  @override
  void dispose() {
    _positions.itemPositions.removeListener(_onScroll);
    super.dispose();
  }

  /// Keeps the current page (and last-read position) in sync while scrolling.
  void _onScroll() {
    final visible = _positions.itemPositions.value.where(
      (p) => p.itemTrailingEdge > 0.1 && p.index > 0,
    );
    if (visible.isEmpty) return;
    if (visible.any((p) => p.index == _opened?.verse)) return;
    _opened = null;
    final verse = visible.map((p) => p.index).reduce((a, b) => a < b ? a : b);
    ref
        .read(readerViewModelProvider.notifier)
        .onVerseShown(VerseRef(_start.surah, verse));
  }

  /// Item 0 is the surah's title, then one item per verse.
  int _indexOf(VerseRef verse) => verse.verse == 1 ? 0 : verse.verse;

  void _openSurah(int surah) {
    if (surah < 1 || surah > AppConstants.totalSurahs) return;
    ref.read(readerViewModelProvider.notifier).goToSurah(surah);
  }

  @override
  Widget build(BuildContext context) {
    // A jump from the index, a bookmark or the wird.
    ref.listen(readerViewModelProvider.select((s) => s.jumps), (_, _) {
      final verse = ref.read(readerViewModelProvider).verse;
      final sameSurah = verse.surah == _start.surah;
      _opened = verse;
      setState(() => _start = verse);
      if (sameSurah && _scroller.isAttached) {
        _scroller.jumpTo(index: _indexOf(verse));
      }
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
              initialScrollIndex: _indexOf(_start),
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
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'السورة السابقة',
                      style: TextStyle(fontSize: 18),
                    ),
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
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'السورة التالية',
                      style: TextStyle(fontSize: 18),
                    ),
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

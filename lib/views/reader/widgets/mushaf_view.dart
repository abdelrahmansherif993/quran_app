import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
// ignore: implementation_imports
import 'package:qcf_quran_lite/src/widgets/surah_header_widget.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/verse_ref.dart';
import '../../../providers/core_providers.dart';
import '../../../viewmodels/reader_view_model.dart';
import 'library_theme.dart';
import 'spoken_page.dart';
import 'word_finder.dart';

/// The surah's title. At-Tawba has no basmala, so the library gives its title
/// one line of the page instead of two, and leaves 8 points empty above and
/// below, which squashes it. It may use most of that empty space.
Widget _surahTitle(int surah) {
  final title = SurahHeaderWidget(suraNumber: surah);
  if (surah != 9) return title;
  return LayoutBuilder(
    builder: (_, line) => OverflowBox(
      minHeight: line.maxHeight + 12,
      maxHeight: line.maxHeight + 12,
      child: title,
    ),
  );
}

/// The printed Madani mushaf, one page per swipe (rendered by qcf_quran_lite).
class MushafView extends ConsumerStatefulWidget {
  const MushafView({super.key, required this.onPress});
  final QuranPress onPress;

  @override
  ConsumerState<MushafView> createState() => _MushafViewState();
}

class _MushafViewState extends ConsumerState<MushafView> {
  late final PageController _controller = PageController(
    initialPage: ref.read(readerViewModelProvider).currentPage - 1,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Jump when the index or a bookmark asks for another page.
    ref.listen(readerViewModelProvider.select((s) => s.currentPage), (_, page) {
      if (_controller.hasClients && _controller.page?.round() != page - 1) {
        _controller.jumpToPage(page - 1);
      }
    });

    final size = MediaQuery.sizeOf(context);
    final palette = context.palette;
    final isDark = palette.isDark;
    final selected = ref.watch(
      readerViewModelProvider.select((s) => s.selectedVerse),
    );
    final selectedWord = ref.watch(
      readerViewModelProvider.select((s) => s.selectedWord),
    );
    final repo = ref.watch(quranRepositoryProvider);

    // On a sideways phone the library makes the (scrolling) page as tall as
    // the screen is wide, which stretches the letters. This is the height at
    // which they keep their shape.
    final twoPages = size.width > size.height && size.height >= 700;
    final pageSize = size.width > size.height && !twoPages
        ? Size(size.width * 1.25, size.height)
        : size;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(size: pageSize),
      child: LibraryTheme(
        isDark: isDark,
        textColor: palette.text,
        child: SpokenPage(
          twoPages: twoPages && size.width >= 1000,
          onVerse: (verse) => widget.onPress(verse, null),
          child: QuranPageView(
            pageController: _controller,
            // Two pages side by side only where neither is squeezed: a big
            // tablet on its side. Otherwise one page, as wide as the screen.
            enableTwoPageLayout: twoPages,
            twoPageMinWidth: 1000,
            isDarkMode: isDark,
            // High contrast: heavier Quran text (white on black).
            ayahStyle: palette.isHighContrast
                ? QuranTextStyles.hafsStyle(
                    fontSize: 23.55,
                    color: palette.text,
                  ).copyWith(fontWeight: FontWeight.w700)
                : null,
            pageBackgroundColor: palette.background,
            // The library lists the verses of a printed line last to first and
            // counts on them being laid out left to right. Under the page view's
            // right-to-left direction Flutter reverses them again, which would
            // put verse 4 before verse 3. The words inside each verse, and the
            // swiping, keep their own right-to-left direction.
            // Checked for all 604 pages in test/mushaf_order_test.dart.
            pageBackgroundBuilder: (_, page) =>
                Directionality(textDirection: TextDirection.ltr, child: page),
            surahHeaderBuilder: (_, surah) => _surahTitle(surah),
            highlights: [
              if (selected != null)
                HighlightVerse(
                  surah: selected.surah,
                  verseNumber: selected.verse,
                  page: repo.pageOf(selected),
                  color: palette.accent,
                ),
            ],
            wordHighlights: [
              if (selectedWord != null)
                WordHighlight(
                  surah: selectedWord.verse.surah,
                  verseNumber: selectedWord.verse.verse,
                  wordIndex: selectedWord.index,
                  backgroundColor: palette.highlight,
                  textColor: palette.accent,
                ),
            ],
            onPageChanged: (page) =>
                ref.read(readerViewModelProvider.notifier).onPageChanged(page),
            onLongPressStart: (s, v, details) {
              final verse = VerseRef(s, v);
              widget.onPress(
                verse,
                wordIndexAt(
                  context,
                  details.globalPosition,
                  repo.glyphWords(verse),
                ),
              );
            },
            onAyahNumberTap: (s, v) => widget.onPress(VerseRef(s, v), null),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/reader_palette.dart';
import '../../../data/models/verse_ref.dart';
import '../../../providers/core_providers.dart';
import '../../../viewmodels/reader_view_model.dart';
import '../../../viewmodels/settings_view_model.dart';
import 'library_theme.dart';

/// The printed Madani mushaf, one page per swipe (rendered by qcf_quran_lite).
class MushafView extends ConsumerStatefulWidget {
  const MushafView({super.key, required this.onVerse});
  final ValueChanged<VerseRef> onVerse;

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

    final palette = context.palette;
    final isNight =
        ref.watch(settingsViewModelProvider.select((s) => s.themeMode)) ==
        ReaderThemeMode.night;
    final selected = ref.watch(
      readerViewModelProvider.select((s) => s.selectedVerse),
    );
    final repo = ref.watch(quranRepositoryProvider);

    return LibraryTheme(
      isDark: isNight,
      textColor: palette.text,
      child: QuranPageView(
        pageController: _controller,
        isDarkMode: isNight,
        pageBackgroundColor: palette.background,
        highlights: [
          if (selected != null)
            HighlightVerse(
              surah: selected.surah,
              verseNumber: selected.verse,
              page: repo.pageOf(selected),
              color: palette.accent,
            ),
        ],
        onPageChanged: (page) =>
            ref.read(readerViewModelProvider.notifier).onPageChanged(page),
        onLongPressStart: (s, v, _) => widget.onVerse(VerseRef(s, v)),
        onAyahNumberTap: (s, v) => widget.onVerse(VerseRef(s, v)),
      ),
    );
  }
}

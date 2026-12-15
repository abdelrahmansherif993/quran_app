import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/ayah.dart';
import '../../data/models/quran_data.dart';
import '../../providers/core_providers.dart';
import '../../viewmodels/reader_view_model.dart';
import '../index/index_screen.dart';
import 'widgets/ayah_actions_sheet.dart';
import 'widgets/mushaf_page.dart';
import 'widgets/reader_footer.dart';
import 'widgets/reader_top_bar.dart';
import 'widgets/settings_sheet.dart';

/// Home screen: the mushaf, one page per swipe, opened at the last read page.
class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quran = ref.watch(quranDataProvider);
    return Scaffold(
      body: SafeArea(
        child: quran.when(
          data: (data) => _Reader(quran: data),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('تعذر تحميل المصحف\n$e')),
        ),
      ),
    );
  }
}

class _Reader extends ConsumerStatefulWidget {
  const _Reader({required this.quran});
  final QuranData quran;

  @override
  ConsumerState<_Reader> createState() => _ReaderState();
}

class _ReaderState extends ConsumerState<_Reader> {
  late final PageController _controller = PageController(
    initialPage: ref.read(readerViewModelProvider).currentPage - 1,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openIndex() =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const IndexScreen()));

  void _openSettings() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const SettingsSheet(),
  );

  Future<void> _onAyahTap(Ayah ayah) async {
    final vm = ref.read(readerViewModelProvider.notifier)..selectAyah(ayah);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AyahActionsSheet(
        ayah: ayah,
        surah: widget.quran.surah(ayah.surahNumber),
      ),
    );
    if (mounted) vm.selectAyah(null);
  }

  @override
  Widget build(BuildContext context) {
    // Jump when another screen (index / bookmarks) asks for a page.
    ref.listen(readerViewModelProvider.select((s) => s.currentPage), (_, page) {
      if (_controller.hasClients && _controller.page?.round() != page - 1) {
        _controller.jumpToPage(page - 1);
      }
    });

    final page = ref.watch(
      readerViewModelProvider.select((s) => s.currentPage),
    );
    final surah = widget.quran.surahOfPage(page);

    return Column(
      children: [
        ReaderTopBar(
          page: page,
          onOpenIndex: _openIndex,
          onOpenSettings: _openSettings,
        ),
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: AppConstants.totalPages,
            onPageChanged: (i) =>
                ref.read(readerViewModelProvider.notifier).onPageChanged(i + 1),
            itemBuilder: (_, i) => MushafPage(
              page: i + 1,
              quran: widget.quran,
              onAyahTap: _onAyahTap,
            ),
          ),
        ),
        Divider(height: 1, color: context.palette.chromeBorder),
        ReaderFooter(
          surahName: surah.name,
          juz: widget.quran.juzOfPage(page),
          onSurahTap: _openIndex,
          onJuzTap: _openIndex,
        ),
      ],
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/reader_settings.dart';
import '../../data/models/verse_ref.dart';
import '../../providers/core_providers.dart';
import '../../viewmodels/reader_view_model.dart';
import '../../viewmodels/settings_view_model.dart';
import '../index/index_screen.dart';
import '../wird/wird_screen.dart';
import 'widgets/go_to_page_sheet.dart';
import 'widgets/large_text_view.dart';
import 'widgets/mushaf_view.dart';
import 'widgets/reader_footer.dart';
import 'widgets/reader_top_bar.dart';
import 'widgets/settings_sheet.dart';
import 'widgets/verse_actions_sheet.dart';
import 'widgets/wird_bar.dart';
import 'widgets/word_sheet.dart';

/// Home screen: the Quran, opened at the last page read.
class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      settingsViewModelProvider.select((s) => s.readingMode),
    );
    final page = ref.watch(
      readerViewModelProvider.select((s) => s.currentPage),
    );
    final repo = ref.watch(quranRepositoryProvider);

    void openIndex({bool search = false}) => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => IndexScreen(startTyping: search)),
    );
    void openWird() =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const WirdScreen()));

    Future<void> onVerse(VerseRef verse) async {
      final vm = ref.read(readerViewModelProvider.notifier)..selectVerse(verse);
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => VerseActionsSheet(verse: verse),
      );
      vm.selectVerse(null);
    }

    // A long press on a word offers its meaning and how it is said.
    Future<void> onPress(VerseRef verse, int? word) async {
      if (word == null) return onVerse(verse);
      final vm = ref.read(readerViewModelProvider.notifier)
        ..selectWord(WordRef(verse, word));
      var openVerse = false;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheet) => WordSheet(
          word: WordRef(verse, word),
          onVerseActions: () {
            openVerse = true;
            Navigator.pop(sheet);
          },
        ),
      );
      vm.selectWord(null);
      if (openVerse && context.mounted) await onVerse(verse);
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ReaderTopBar(
              page: page,
              onOpenIndex: openIndex,
              onOpenWird: openWird,
              onPageTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => GoToPageSheet(page: page),
              ),
              onOpenSettings: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const SettingsSheet(),
              ),
            ),
            Expanded(
              child: mode == ReadingMode.mushaf
                  ? MushafView(onPress: onPress)
                  : LargeTextView(onPress: onPress),
            ),
            WirdBar(page: page, onOpen: openWird),
            Divider(height: 1, color: context.palette.chromeBorder),
            ReaderFooter(
              title: repo.pageTitle(page),
              juz: repo.juzOfPage(page),
              onTitleTap: openIndex,
              onSearch: () => openIndex(search: true),
            ),
          ],
        ),
      ),
    );
  }
}

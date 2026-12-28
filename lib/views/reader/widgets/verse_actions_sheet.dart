import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';
import '../../../data/models/verse_ref.dart';
import '../../../providers/core_providers.dart';
import '../../../viewmodels/bookmarks_view_model.dart';

/// Actions for a pressed verse: copy it or bookmark its page.
class VerseActionsSheet extends ConsumerWidget {
  const VerseActionsSheet({super.key, required this.verse});
  final VerseRef verse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final repo = ref.watch(quranRepositoryProvider);
    final page = repo.pageOf(verse);
    final text = repo.verseText(verse);
    final bookmarked = ref.watch(isPageBookmarkedProvider(page));
    final reference =
        '${repo.surah(verse.surah).fullName} - '
        'الآية ${ArabicUtils.toArabicDigits(verse.verse)}';

    return SafeArea(
      // Scrolls when the phone is on its side.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              reference,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: SingleChildScrollView(
                child: Text(
                  repo.glyphText(verse),
                  key: const Key('verse-text'),
                  semanticsLabel: text,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: QuranTextStyles.hafsStyle(
                    fontSize: 26,
                    color: palette.text,
                  ),
                ),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.copy_rounded, size: 30),
              title: const Text('نسخ الآية', style: TextStyle(fontSize: 19)),
              onTap: () async {
                await Clipboard.setData(
                  ClipboardData(text: '﴿$text﴾\n[$reference]'),
                );
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('تم نسخ الآية')));
              },
            ),
            ListTile(
              leading: Icon(
                bookmarked
                    ? Icons.bookmark_remove_rounded
                    : Icons.bookmark_add_rounded,
                size: 30,
              ),
              title: Text(
                bookmarked ? 'إزالة علامة الصفحة' : 'حفظ علامة على الصفحة',
                style: const TextStyle(fontSize: 19),
              ),
              onTap: () {
                ref.read(bookmarksViewModelProvider.notifier).toggle(page);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';
import '../../../data/models/ayah.dart';
import '../../../data/models/surah.dart';
import '../../../viewmodels/bookmarks_view_model.dart';

/// Actions for a tapped verse: copy it or bookmark its page.
class AyahActionsSheet extends ConsumerWidget {
  const AyahActionsSheet({super.key, required this.ayah, required this.surah});

  final Ayah ayah;
  final Surah surah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final bookmarked = ref.watch(isPageBookmarkedProvider(ayah.page));
    final reference =
        '${surah.fullName} - الآية ${ArabicUtils.toArabicDigits(ayah.number)}';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(reference, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: SingleChildScrollView(
                child: Text(
                  ayah.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppConstants.quranFont,
                    fontSize: 22,
                    height: 2,
                    color: palette.text,
                  ),
                ),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('نسخ الآية'),
              onTap: () async {
                await Clipboard.setData(
                  ClipboardData(text: '﴿${ayah.text}﴾\n[$reference]'),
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
              ),
              title: Text(
                bookmarked ? 'إزالة علامة الصفحة' : 'حفظ علامة على الصفحة',
              ),
              onTap: () {
                ref.read(bookmarksViewModelProvider.notifier).toggle(ayah.page);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

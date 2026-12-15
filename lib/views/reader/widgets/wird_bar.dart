import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';
import '../../../viewmodels/wird_view_model.dart';

/// Shown while reading inside today's wird: how far along, and a
/// "done" button on its last page.
class WirdBar extends ConsumerWidget {
  const WirdBar({super.key, required this.page, required this.onOpen});

  final int page;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(wirdTodayProvider);
    if (today == null || !today.contains(page)) return const SizedBox.shrink();
    final palette = context.palette;
    final atEnd = page == today.toPage;
    final n = ArabicUtils.toArabicDigits;

    return Material(
      color: palette.accent.withValues(
        alpha: palette.isHighContrast ? 1 : 0.14,
      ),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Icon(
                Icons.event_available_rounded,
                size: 26,
                color: palette.isHighContrast ? Colors.black : palette.accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'ورد اليوم: صفحة ${n(page - today.fromPage + 1)} من ${n(today.pageCount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: palette.isHighContrast ? Colors.black : palette.text,
                  ),
                ),
              ),
              if (atEnd)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    textStyle: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () {
                    ref.read(wirdViewModelProvider.notifier).markTodayDone();
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(
                            'تقبّل الله منك. تم ورد اليوم',
                            style: TextStyle(fontSize: 18),
                          ),
                        ),
                      );
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('تم'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

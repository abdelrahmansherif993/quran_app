import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';
import '../../../viewmodels/bookmarks_view_model.dart';

/// Floating controls above the page: index, bookmark, page number, settings.
class ReaderTopBar extends ConsumerWidget {
  const ReaderTopBar({
    super.key,
    required this.page,
    required this.onOpenIndex,
    required this.onOpenSettings,
    required this.onOpenWird,
  });

  final int page;
  final VoidCallback onOpenIndex;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenWird;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final bookmarked = ref.watch(isPageBookmarkedProvider(page));

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Row(
        children: [
          _Capsule(
            children: [
              _BarButton(
                icon: Icons.menu_book_rounded,
                tooltip: 'الفهرس',
                onTap: onOpenIndex,
              ),
              _BarButton(
                icon: bookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                tooltip: bookmarked ? 'إزالة العلامة' : 'حفظ الصفحة',
                color: bookmarked ? palette.accent : null,
                onTap: () {
                  ref.read(bookmarksViewModelProvider.notifier).toggle(page);
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        duration: const Duration(seconds: 1),
                        content: Text(
                          bookmarked
                              ? 'تمت إزالة العلامة'
                              : 'تم حفظ الصفحة ${ArabicUtils.toArabicDigits(page)}',
                        ),
                      ),
                    );
                },
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.isHighContrast
                        ? palette.background
                        : palette.chromeBorder.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                    border: palette.isHighContrast
                        ? Border.all(color: palette.text, width: 2)
                        : null,
                  ),
                  child: Text(
                    ArabicUtils.toArabicDigits(page),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: palette.isHighContrast
                          ? palette.text
                          : palette.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
          _Capsule(
            children: [
              _BarButton(
                icon: Icons.event_available_rounded,
                tooltip: 'وِردي اليومي',
                onTap: onOpenWird,
              ),
              _BarButton(
                icon: Icons.tune_rounded,
                tooltip: 'الإعدادات',
                onTap: onOpenSettings,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Capsule extends StatelessWidget {
  const _Capsule({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.chrome,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: palette.chromeBorder,
          width: palette.isHighContrast ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
    // Grows with the app-wide size setting, as far as the four buttons and
    // the page number fit side by side (small or zoomed phone screens).
    icon: Icon(
      icon,
      size: math.min(
        MediaQuery.textScalerOf(context).scale(30),
        (MediaQuery.sizeOf(context).width - 128) / 4 - 16,
      ),
    ),
    tooltip: tooltip,
    color: color ?? context.palette.text,
    onPressed: onTap,
  );
}

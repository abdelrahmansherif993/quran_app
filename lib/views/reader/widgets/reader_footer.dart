import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';

/// Bottom strip: surah name(s) on the page, search, and the juz.
class ReaderFooter extends StatelessWidget {
  const ReaderFooter({
    super.key,
    required this.title,
    required this.juz,
    required this.onTitleTap,
    required this.onSearch,
  });

  final String title;
  final int juz;
  final VoidCallback onTitleTap;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
    child: Row(
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Chip(label: title, onTap: onTitleTap),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.outlined(
          tooltip: 'بحث',
          icon: Icon(
            Icons.search_rounded,
            size: MediaQuery.textScalerOf(context).scale(26),
          ),
          color: context.palette.text,
          onPressed: onSearch,
        ),
        const SizedBox(width: 8),
        _Chip(
          label: 'الجزء ${ArabicUtils.toArabicDigits(juz)}',
          onTap: onTitleTap,
        ),
      ],
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.chrome,
      shape: StadiumBorder(
        side: BorderSide(
          color: palette.chromeBorder,
          width: palette.isHighContrast ? 2 : 1,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          // Shrinks to fit rather than cutting the surah's name short.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: palette.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

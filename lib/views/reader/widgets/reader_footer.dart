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
  Widget build(BuildContext context) {
    // A small phone with very large text: names on two lines stay readable,
    // where one line would have to shrink a lot.
    final narrow =
        MediaQuery.textScalerOf(context).scale(390) /
            MediaQuery.sizeOf(context).width >
        1.5;
    String fit(String label) => !narrow
        ? label
        : label.contains(' • ')
        ? label.replaceFirst(' • ', ' •\n')
        : label.replaceFirst(' ', '\n');
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _Chip(label: fit(title), onTap: onTitleTap),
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
            label: fit('الجزء ${ArabicUtils.toArabicDigits(juz)}'),
            onTap: onTitleTap,
          ),
        ],
      ),
    );
  }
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
              textAlign: TextAlign.center,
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

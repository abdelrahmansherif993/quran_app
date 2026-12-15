import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';

/// Bottom strip: surah name and juz.
class ReaderFooter extends StatelessWidget {
  const ReaderFooter({
    super.key,
    required this.surahName,
    required this.juz,
    required this.onSurahTap,
    required this.onJuzTap,
  });

  final String surahName;
  final int juz;
  final VoidCallback onSurahTap;
  final VoidCallback onJuzTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _Chip(label: 'سورة $surahName', onTap: onSurahTap),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _Chip(
                label: 'الجزء ${ArabicUtils.toArabicDigits(juz)}',
                onTap: onJuzTap,
              ),
            ),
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
      shape: StadiumBorder(side: BorderSide(color: palette.chromeBorder)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: palette.text,
            ),
          ),
        ),
      ),
    );
  }
}

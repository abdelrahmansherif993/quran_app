import 'package:material_ui/material_ui.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';
import '../../../data/models/surah.dart';

/// Decorated frame shown where a surah begins, followed by the basmala.
class SurahHeader extends StatelessWidget {
  const SurahHeader({super.key, required this.surah, required this.fontSize});

  final Surah surah;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final infoStyle = TextStyle(
      fontSize: fontSize * 0.5,
      color: palette.muted,
      fontWeight: FontWeight.w600,
    );

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(top: 8, bottom: 4),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            border: Border.all(color: palette.markerRing, width: 1.5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            decoration: BoxDecoration(
              color: palette.markerFill.withValues(alpha: 0.08),
              border: Border.all(color: palette.markerFill, width: 1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Text(
                  'آياتها ${ArabicUtils.toArabicDigits(surah.ayahCount)}',
                  style: infoStyle,
                ),
                Expanded(
                  child: Text(
                    surah.fullName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppConstants.quranFont,
                      fontSize: fontSize * 1.1,
                      color: palette.text,
                      height: 1.9,
                    ),
                  ),
                ),
                Text(surah.revelationType.label, style: infoStyle),
              ],
            ),
          ),
        ),
        if (surah.hasBasmalaHeader)
          Text(
            AppConstants.basmala,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppConstants.quranFont,
              fontSize: fontSize,
              color: palette.text,
              height: 2.1,
            ),
          ),
      ],
    );
  }
}

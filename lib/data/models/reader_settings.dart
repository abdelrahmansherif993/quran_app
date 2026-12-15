import 'package:material_ui/material_ui.dart' show immutable;

import '../../core/constants.dart';
import '../../core/theme/reader_palette.dart';

@immutable
class ReaderSettings {
  const ReaderSettings({
    this.fontSize = AppConstants.defaultFontSize,
    this.themeMode = ReaderThemeMode.cream,
  });

  final double fontSize;
  final ReaderThemeMode themeMode;

  ReaderSettings copyWith({double? fontSize, ReaderThemeMode? themeMode}) =>
      ReaderSettings(
        fontSize: fontSize ?? this.fontSize,
        themeMode: themeMode ?? this.themeMode,
      );
}

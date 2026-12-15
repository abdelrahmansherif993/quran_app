import 'package:material_ui/material_ui.dart' show immutable;

import '../../core/constants.dart';
import '../../core/theme/reader_palette.dart';

/// How the Quran is shown.
enum ReadingMode {
  /// Exact printed Madani pages (fixed layout, fills the screen width).
  mushaf('صفحات المصحف'),

  /// One surah as a scrolling list, with an adjustable text size.
  largeText('خط كبير');

  const ReadingMode(this.label);
  final String label;
}

@immutable
class ReaderSettings {
  const ReaderSettings({
    this.fontSize = AppConstants.defaultFontSize,
    this.themeMode = ReaderThemeMode.cream,
    this.readingMode = ReadingMode.mushaf,
  });

  final double fontSize;
  final ReaderThemeMode themeMode;
  final ReadingMode readingMode;

  ReaderSettings copyWith({
    double? fontSize,
    ReaderThemeMode? themeMode,
    ReadingMode? readingMode,
  }) => ReaderSettings(
    fontSize: fontSize ?? this.fontSize,
    themeMode: themeMode ?? this.themeMode,
    readingMode: readingMode ?? this.readingMode,
  );
}

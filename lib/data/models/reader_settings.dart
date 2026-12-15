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

/// Size of the app's own words and buttons (menus, index, settings).
/// The Quran text has its own size control.
enum UiScale {
  normal('عادي', 1.0),
  large('كبير', 1.15),
  extraLarge('كبير جدًا', 1.3);

  const UiScale(this.label, this.factor);
  final String label;
  final double factor;
}

@immutable
class ReaderSettings {
  const ReaderSettings({
    this.fontSize = AppConstants.defaultFontSize,
    this.themeMode = ReaderThemeMode.cream,
    this.readingMode = ReadingMode.mushaf,
    this.uiScale = UiScale.normal,
    this.keepScreenOn = true,
  });

  final double fontSize;
  final ReaderThemeMode themeMode;
  final ReadingMode readingMode;
  final UiScale uiScale;

  /// Stop the screen from dimming and locking while the app is open.
  final bool keepScreenOn;

  ReaderSettings copyWith({
    double? fontSize,
    ReaderThemeMode? themeMode,
    ReadingMode? readingMode,
    UiScale? uiScale,
    bool? keepScreenOn,
  }) => ReaderSettings(
    fontSize: fontSize ?? this.fontSize,
    themeMode: themeMode ?? this.themeMode,
    readingMode: readingMode ?? this.readingMode,
    uiScale: uiScale ?? this.uiScale,
    keepScreenOn: keepScreenOn ?? this.keepScreenOn,
  );
}

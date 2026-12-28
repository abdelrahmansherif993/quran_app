import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'reader_palette.dart';

abstract final class AppTheme {
  /// Clock and battery icons that show against the page, over its own color.
  static SystemUiOverlayStyle systemBars(ReaderThemeMode mode) {
    final palette = ReaderPalette.of(mode);
    final icons = palette.isDark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons, // Android
      statusBarBrightness: palette.brightness, // iOS
      systemNavigationBarColor: palette.background,
      systemNavigationBarIconBrightness: icons,
    );
  }

  static ThemeData build(ReaderThemeMode mode) {
    final palette = ReaderPalette.of(mode);
    final highContrast = mode == ReaderThemeMode.highContrast;
    var scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8A6D3B),
      brightness: palette.brightness,
    ).copyWith(surface: palette.background);
    if (highContrast) {
      scheme = scheme.copyWith(
        primary: palette.accent,
        onPrimary: Colors.black,
        secondaryContainer: palette.accent,
        onSecondaryContainer: Colors.black,
        onSurface: palette.text,
        onSurfaceVariant: palette.text,
        outline: palette.text,
        outlineVariant: palette.text,
        surfaceContainerHighest: palette.background,
      );
    }

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.text,
        elevation: 0,
        systemOverlayStyle: systemBars(mode),
        centerTitle: true,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.chrome,
        showDragHandle: true,
        shape: highContrast
            ? RoundedRectangleBorder(
                side: BorderSide(color: palette.text, width: 2),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              )
            : null,
      ),
      dividerTheme: DividerThemeData(
        color: palette.chromeBorder,
        thickness: highContrast ? 2 : null,
      ),
      extensions: [ReaderPaletteExtension(palette)],
    );
    if (!highContrast) return base;
    return base.copyWith(textTheme: _bold(base.textTheme));
  }

  static TextTheme _bold(TextTheme t) {
    TextStyle? b(TextStyle? s) => s?.copyWith(fontWeight: FontWeight.w800);
    return t.copyWith(
      displayLarge: b(t.displayLarge),
      displayMedium: b(t.displayMedium),
      displaySmall: b(t.displaySmall),
      headlineLarge: b(t.headlineLarge),
      headlineMedium: b(t.headlineMedium),
      headlineSmall: b(t.headlineSmall),
      titleLarge: b(t.titleLarge),
      titleMedium: b(t.titleMedium),
      titleSmall: b(t.titleSmall),
      bodyLarge: b(t.bodyLarge),
      bodyMedium: b(t.bodyMedium),
      bodySmall: b(t.bodySmall),
      labelLarge: b(t.labelLarge),
      labelMedium: b(t.labelMedium),
      labelSmall: b(t.labelSmall),
    );
  }
}

/// Exposes the [ReaderPalette] through the widget tree's [Theme].
class ReaderPaletteExtension extends ThemeExtension<ReaderPaletteExtension> {
  const ReaderPaletteExtension(this.palette);
  final ReaderPalette palette;

  @override
  ReaderPaletteExtension copyWith({ReaderPalette? palette}) =>
      ReaderPaletteExtension(palette ?? this.palette);

  @override
  ReaderPaletteExtension lerp(ReaderPaletteExtension? other, double t) =>
      t < 0.5 ? this : (other ?? this);
}

extension ReaderPaletteContext on BuildContext {
  ReaderPalette get palette =>
      Theme.of(this).extension<ReaderPaletteExtension>()!.palette;
}

import 'package:material_ui/material_ui.dart';

import 'reader_palette.dart';

abstract final class AppTheme {
  static ThemeData build(ReaderThemeMode mode) {
    final palette = ReaderPalette.of(mode);
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8A6D3B),
      brightness: palette.brightness,
    ).copyWith(surface: palette.background);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.text,
        elevation: 0,
        centerTitle: true,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.chrome,
        showDragHandle: true,
      ),
      extensions: [ReaderPaletteExtension(palette)],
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

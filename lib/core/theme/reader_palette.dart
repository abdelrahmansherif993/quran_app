import 'package:material_ui/material_ui.dart';

/// The reading themes the user can pick from.
enum ReaderThemeMode {
  cream('كريمي'),
  white('أبيض'),
  night('ليلي'),

  /// White on black with bold words, for weak eyesight.
  highContrast('تباين عالي');

  const ReaderThemeMode(this.label);
  final String label;
}

/// Colors used to paint a mushaf page.
@immutable
class ReaderPalette {
  const ReaderPalette({
    required this.background,
    required this.text,
    required this.muted,
    required this.chrome,
    required this.chromeBorder,
    required this.markerFill,
    required this.markerRing,
    required this.markerInner,
    required this.highlight,
    required this.accent,
    required this.brightness,
    this.isHighContrast = false,
  });

  final Color background;
  final Color text;
  final Color muted;
  final Color chrome;
  final Color chromeBorder;
  final Color markerFill;
  final Color markerRing;
  final Color markerInner;
  final Color highlight;
  final Color accent;
  final Brightness brightness;

  /// High contrast: everything bold and outlined.
  final bool isHighContrast;

  static ReaderPalette of(ReaderThemeMode mode) => switch (mode) {
    ReaderThemeMode.cream => const ReaderPalette(
      background: Color(0xFFEFEBE3),
      text: Color(0xFF111111),
      muted: Color(0xFF3D3A35),
      chrome: Color(0xFFF7F4EE),
      chromeBorder: Color(0xFFD9D4CA),
      markerFill: Color(0xFF4A3B28),
      markerRing: Color(0xFFB8955A),
      markerInner: Color(0xFFF3EEE2),
      highlight: Color(0x33B8955A),
      accent: Color(0xFFA8322D),
      brightness: Brightness.light,
    ),
    ReaderThemeMode.white => const ReaderPalette(
      background: Color(0xFFFFFFFF),
      text: Color(0xFF000000),
      muted: Color(0xFF444444),
      chrome: Color(0xFFF6F6F6),
      chromeBorder: Color(0xFFDDDDDD),
      markerFill: Color(0xFF2E4A3B),
      markerRing: Color(0xFFB8955A),
      markerInner: Color(0xFFFFFFFF),
      highlight: Color(0x332E7D5B),
      accent: Color(0xFF2E7D5B),
      brightness: Brightness.light,
    ),
    ReaderThemeMode.night => const ReaderPalette(
      background: Color(0xFF14130F),
      text: Color(0xFFE9E4D8),
      muted: Color(0xFFB9B2A3),
      chrome: Color(0xFF24221D),
      chromeBorder: Color(0xFF3A372F),
      markerFill: Color(0xFFB8955A),
      markerRing: Color(0xFF6B5636),
      markerInner: Color(0xFF14130F),
      highlight: Color(0x40B8955A),
      accent: Color(0xFFD9A066),
      brightness: Brightness.dark,
    ),
    ReaderThemeMode.highContrast => const ReaderPalette(
      background: Color(0xFF000000),
      text: Color(0xFFFFFFFF),
      muted: Color(0xFFFFFFFF),
      chrome: Color(0xFF000000),
      chromeBorder: Color(0xFFFFFFFF),
      markerFill: Color(0xFFFFD400),
      markerRing: Color(0xFFFFFFFF),
      markerInner: Color(0xFF000000),
      highlight: Color(0x66FFD400),
      accent: Color(0xFFFFD400),
      brightness: Brightness.dark,
      isHighContrast: true,
    ),
  };

  bool get isDark => brightness == Brightness.dark;
}

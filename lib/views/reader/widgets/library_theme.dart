// The library this widget serves is built on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as fm;
import 'package:material_ui/material_ui.dart';

/// qcf_quran_lite reads colors from `package:flutter/material.dart`'s
/// [fm.Theme], while this app uses `material_ui`. This passes the reading
/// theme's brightness and text color through so the library's surah headers
/// and basmala stay readable in the dark themes.
///
/// It also turns off the app-wide text scaling: the Quran has its own size
/// control, and the printed mushaf pages must keep their exact layout.
class LibraryTheme extends StatelessWidget {
  const LibraryTheme({
    super.key,
    required this.isDark,
    required this.textColor,
    required this.child,
  });

  final bool isDark;
  final Color textColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = fm.ThemeData(
      brightness: isDark ? Brightness.dark : Brightness.light,
    );
    return MediaQuery.withNoTextScaling(
      child: fm.Theme(
        data: base.copyWith(
          textTheme: base.textTheme.apply(
            bodyColor: textColor,
            displayColor: textColor,
          ),
        ),
        child: child,
      ),
    );
  }
}

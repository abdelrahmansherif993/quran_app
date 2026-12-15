import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';

/// The ornamental end-of-verse marker with the verse number inside.
class AyahMarker extends StatelessWidget {
  const AyahMarker({super.key, required this.number, required this.size});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RosettePainter(
          fill: palette.markerFill,
          ring: palette.markerRing,
          inner: palette.markerInner,
        ),
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(top: size * 0.06),
            child: Text(
              ArabicUtils.toArabicDigits(number),
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: size * (number > 99 ? 0.34 : 0.42),
                fontWeight: FontWeight.w700,
                color: palette.text,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RosettePainter extends CustomPainter {
  _RosettePainter({
    required this.fill,
    required this.ring,
    required this.inner,
  });

  final Color fill;
  final Color ring;
  final Color inner;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    // Scalloped outer ring: a circle with 12 small bumps around it.
    const bumps = 12;
    final outer = Path();
    for (var i = 0; i <= bumps * 8; i++) {
      final t = i / (bumps * 8) * 2 * math.pi;
      final r = radius * (0.9 + 0.1 * math.cos(bumps * t).abs());
      final p = center + Offset(math.cos(t) * r, math.sin(t) * r);
      i == 0 ? outer.moveTo(p.dx, p.dy) : outer.lineTo(p.dx, p.dy);
    }
    outer.close();

    canvas.drawPath(outer, Paint()..color = fill);
    canvas.drawPath(
      outer,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.06,
    );
    canvas.drawCircle(center, radius * 0.7, Paint()..color = ring);
    canvas.drawCircle(center, radius * 0.62, Paint()..color = inner);
  }

  @override
  bool shouldRepaint(_RosettePainter old) =>
      old.fill != fill || old.ring != ring || old.inner != inner;
}

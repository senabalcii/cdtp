import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Semicircle gauge for the robot tilt, −[range]…+[range] degrees
/// (s2-dashboard.md: −30°…+30°). The needle is clamped to the range; the
/// band of ±[warningDeg] around upright is drawn as the normal zone.
class TiltGauge extends StatelessWidget {
  const TiltGauge({
    super.key,
    required this.tiltDeg,
    required this.needleColor,
    required this.trackColor,
    required this.zoneColor,
    required this.warningDeg,
    this.range = 30,
    this.maxWidth = 140,
  });

  /// Current tilt; null draws no needle (no data).
  final double? tiltDeg;
  final Color needleColor;
  final Color trackColor;
  final Color zoneColor;
  final double range;
  final double warningDeg;
  /// The gauge takes the available width up to this, keeping its shape.
  final double maxWidth;

  /// Needle angle in radians from straight up, clamped to the gauge.
  static double needleAngle(double tiltDeg, double range) {
    final double clamped = tiltDeg.clamp(-range, range);
    return clamped / range * (math.pi / 2);
  }

  @override
  Widget build(BuildContext context) {
    final double? tilt = tiltDeg;
    return Semantics(
      container: true,
      label: tilt == null
          ? 'Eğim göstergesi, veri yok'
          : 'Eğim göstergesi, ${tilt.toStringAsFixed(1).replaceAll('.', ',')} derece',
      // ConstrainedBox + AspectRatio (not LayoutBuilder) so the gauge also
      // works inside IntrinsicHeight.
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: AspectRatio(
          aspectRatio: 1 / 0.55,
          child: CustomPaint(
            painter: _TiltGaugePainter(
              angle: tilt == null ? null : needleAngle(tilt, range),
              zoneHalfAngle: needleAngle(warningDeg, range),
              needleColor: needleColor,
              trackColor: trackColor,
              zoneColor: zoneColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _TiltGaugePainter extends CustomPainter {
  _TiltGaugePainter({
    required this.angle,
    required this.zoneHalfAngle,
    required this.needleColor,
    required this.trackColor,
    required this.zoneColor,
  });

  final double? angle;
  final double zoneHalfAngle;
  final Color needleColor;
  final Color trackColor;
  final Color zoneColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height - 4);
    final double radius = math.min(size.width / 2, size.height - 4) - 6;
    final Rect arc = Rect.fromCircle(center: center, radius: radius);
    final Paint track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arc, math.pi, math.pi, false, track);
    final Paint zone = Paint()
      ..color = zoneColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawArc(arc, -math.pi / 2 - zoneHalfAngle, 2 * zoneHalfAngle, false, zone);

    final double? a = angle;
    if (a == null) {
      return;
    }
    final Offset tip = center +
        Offset(math.sin(a) * (radius - 2), -math.cos(a) * (radius - 2));
    final Paint needle = Paint()
      ..color = needleColor
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, tip, needle);
    canvas.drawCircle(center, 6, Paint()..color = needleColor);
  }

  @override
  bool shouldRepaint(_TiltGaugePainter old) =>
      old.angle != angle ||
      old.zoneHalfAngle != zoneHalfAngle ||
      old.needleColor != needleColor ||
      old.trackColor != trackColor ||
      old.zoneColor != zoneColor;
}

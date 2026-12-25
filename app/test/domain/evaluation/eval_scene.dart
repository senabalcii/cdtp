// Synthetic recorded tests for the evaluation engine (MD-10).
// Frames every 50 ms (20 fps) so that times are exact in microseconds.
import 'package:cdtp_app/domain/evaluation/eval_input.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';

Duration sec(double s) => Duration(microseconds: (s * 1e6).round());

/// Camera samples from 0 to [until] s every 50 ms.
List<CamSample> camera(
  double until,
  Point2? Function(double t) pos, {
  double Function(double t)? heading,
  double Function(double t)? height,
  double Function(double t)? tilt,
  bool Function(double t)? box,
}) {
  final List<CamSample> out = <CamSample>[];
  final int n = (until * 20).round();
  for (int k = 0; k <= n; k++) {
    final double t = k / 20;
    final Point2? p = pos(t);
    out.add(CamSample(
      Duration(milliseconds: k * 50),
      position: p,
      headingDeg: p == null ? null : (heading?.call(t) ?? 0),
      heightM: p == null ? null : (height?.call(t) ?? 0),
      tiltDeg: p == null ? null : (tilt?.call(t) ?? 0),
      boxSeen: box?.call(t) ?? true,
    ));
  }
  return out;
}

/// Telemetry at 1 Hz from 0,5 s; [skip] returns true for seconds whose
/// message is missing.
List<TelemetrySample> telemetry(
  double until, {
  double Function(double t)? tilt,
  bool Function(double t)? charging,
  bool Function(double t)? fallen,
  bool Function(double t)? skip,
}) {
  final List<TelemetrySample> out = <TelemetrySample>[];
  for (double t = 0.5; t <= until; t += 1) {
    if (skip?.call(t) ?? false) {
      continue;
    }
    out.add(TelemetrySample(
      sec(t),
      tiltDeg: tilt?.call(t) ?? 0,
      charging: charging?.call(t) ?? false,
      fallenState: fallen?.call(t) ?? false,
    ));
  }
  return out;
}

/// Still at the origin until [startS], then 1 m/s along [dir] (unit
/// vector) until [distance] m, then still.
Point2 Function(double t) moveTo(double distance,
    {double startS = 2, Point2 dir = const Point2(1, 0)}) {
  return (double t) {
    final double d = t < startS
        ? 0
        : (t - startS) > distance
            ? distance
            : (t - startS);
    return Point2(dir.x * d, dir.y * d);
  };
}

import 'package:cdtp_app/core/motion_config.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/motion_state.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

Duration ms(int v) => Duration(milliseconds: v);

/// Samples every 66 ms from t = 0 to [untilMs], positions/headings from
/// the given functions of time (s).
List<TrackSample> samples(
  int untilMs, {
  Point2 Function(double s)? pos,
  double Function(double s)? heading,
  bool Function(double s)? visible,
}) {
  final List<TrackSample> out = <TrackSample>[];
  for (int t = 0; t <= untilMs; t += 66) {
    final double s = t / 1000;
    final bool v = visible?.call(s) ?? true;
    out.add(TrackSample(
      t: ms(t),
      robotVisible: v,
      position: v ? (pos?.call(s) ?? const Point2(0, 0)) : null,
      headingDeg: v ? (heading?.call(s) ?? 0) : null,
    ));
  }
  return out;
}

void main() {
  test('standing still is static balance without a direction', () {
    final MotionState m = classifyMotion(samples(2000), ms(1980));
    expect(m.kind, MotionKind.staticBalance);
    expect(m.direction, isNull);
  });

  test('moving forward / backward / sideways at 0,2 m/s', () {
    expect(
        classifyMotion(samples(2000, pos: (double s) => Point2(0.2 * s, 0)),
                ms(1980))
            .direction,
        MoveDirection.forward);
    final MotionState back =
        classifyMotion(samples(2000, pos: (double s) => Point2(-0.2 * s, 0)), ms(1980));
    expect(back.kind, MotionKind.moving);
    expect(back.direction, MoveDirection.backward);
    expect(back.speedMps, closeTo(0.2, 0.01));
    expect(
        classifyMotion(samples(2000, pos: (double s) => Point2(0, 0.2 * s)),
                ms(1980))
            .direction,
        MoveDirection.left);
    expect(
        classifyMotion(samples(2000, pos: (double s) => Point2(0, -0.2 * s)),
                ms(1980))
            .direction,
        MoveDirection.right);
  });

  test('direction is in the robot frame: forward after a 90° left turn', () {
    // Robot heading +90° (facing the start frame's left), moving along +y.
    final MotionState m = classifyMotion(
        samples(2000,
            pos: (double s) => Point2(0, 0.2 * s), heading: (double s) => 90),
        ms(1980));
    expect(m.direction, MoveDirection.forward);
  });

  test('turning in place: Dönüyor with the turn side', () {
    final MotionState left = classifyMotion(
        samples(2000, heading: (double s) => 30 * s), ms(1980));
    expect(left.kind, MotionKind.turning);
    expect(left.direction, MoveDirection.left);
    expect(left.turnDegPerS, closeTo(30, 1));
    expect(
        classifyMotion(samples(2000, heading: (double s) => -30 * s), ms(1980))
            .direction,
        MoveDirection.right);
  });

  test('turn rate across ±180° is unwrapped', () {
    final MotionState m = classifyMotion(
        samples(2000, heading: (double s) {
          final double h = 170 + 40 * s;
          return h > 180 ? h - 360 : h;
        }),
        ms(1980));
    expect(m.turnDegPerS, closeTo(40, 1));
  });

  test('large tilt is Toparlanıyor, even without camera samples', () {
    expect(classifyMotion(samples(2000), ms(1980), tiltDeg: 12).kind,
        MotionKind.recovering);
    expect(classifyMotion(const <TrackSample>[], ms(1980), tiltDeg: -15).kind,
        MotionKind.recovering);
    expect(classifyMotion(samples(2000), ms(1980), tiltDeg: 9.9).kind,
        MotionKind.staticBalance);
  });

  test('a change shows within 0,5 s', () {
    // Still until 1,0 s, then 0,2 m/s forward.
    final List<TrackSample> s = samples(3000,
        pos: (double t) => Point2(t < 1 ? 0 : 0.2 * (t - 1), 0));
    Duration? firstMoving;
    for (final TrackSample x in s) {
      if (x.t >= ms(1000) &&
          classifyMotion(s, x.t).kind == MotionKind.moving) {
        firstMoving = x.t;
        break;
      }
    }
    expect(firstMoving, isNotNull);
    expect(firstMoving! - ms(1000), lessThanOrEqualTo(ms(500)));
    expect(MotionConfig.window, lessThanOrEqualTo(ms(500)));
  });

  test('no samples in the window: unknown', () {
    expect(classifyMotion(samples(500, visible: (double s) => false), ms(500)).kind,
        isNull);
  });
}

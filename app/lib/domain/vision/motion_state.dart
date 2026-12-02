import 'dart:math' as math;

import '../../core/motion_config.dart';
import 'geometry.dart';
import 'motion_tracker.dart';

/// What the robot is doing (spec 5.2, Ö4-2; MD-9).
enum MotionKind {
  staticBalance('Statik denge'),
  moving('Hareket ediyor'),
  turning('Dönüyor'),
  recovering('Toparlanıyor');

  const MotionKind(this.label);

  final String label;
}

/// Direction of the current movement, in the robot's own frame.
enum MoveDirection {
  forward('İleri'),
  backward('Geri'),
  right('Sağa'),
  left('Sola');

  const MoveDirection(this.label);

  final String label;
}

/// Live classification for S4.
class MotionState {
  const MotionState(this.kind, this.direction, {this.speedMps, this.turnDegPerS});

  /// Nothing known yet (marker not seen in the window).
  static const MotionState unknown = MotionState(null, null);

  final MotionKind? kind;
  final MoveDirection? direction;
  final double? speedMps;
  final double? turnDegPerS;
}

/// Classifies the robot's motion from the samples of the last
/// [MotionConfig.window] ending at [now], and the latest tilt.
///
/// - Toparlanıyor: |tilt| > [MotionConfig.recoveringTiltDeg] (telemetry).
/// - Dönüyor: turn rate ≥ [MotionConfig.turningDegPerS] and not moving
///   faster than [MotionConfig.movingSpeedMps].
/// - Hareket ediyor: speed ≥ [MotionConfig.movingSpeedMps].
/// - Statik denge otherwise.
/// Direction: the displacement in the robot frame (forward/back, left/
/// right whichever is larger); for turning in place, the turn side.
MotionState classifyMotion(
  List<TrackSample> samples,
  Duration now, {
  double? tiltDeg,
}) {
  final Duration from = now - MotionConfig.window;
  final List<TrackSample> win = <TrackSample>[
    for (final TrackSample s in samples)
      if (s.t >= from && s.t <= now && s.robotVisible && s.position != null) s,
  ];
  final bool recovering =
      tiltDeg != null && tiltDeg.abs() > MotionConfig.recoveringTiltDeg;
  if (win.length < 2) {
    return recovering
        ? const MotionState(MotionKind.recovering, null)
        : MotionState.unknown;
  }
  final TrackSample a = win.first;
  final TrackSample b = win.last;
  final double dt = (b.t - a.t).inMicroseconds / 1e6;
  if (dt <= 0) {
    return MotionState.unknown;
  }
  final Point2 d = b.position! - a.position!;
  final double speed = math.sqrt(d.x * d.x + d.y * d.y) / dt;
  double? turn;
  if (a.headingDeg != null && b.headingDeg != null) {
    double dh = b.headingDeg! - a.headingDeg!;
    while (dh > 180) {
      dh -= 360;
    }
    while (dh < -180) {
      dh += 360;
    }
    turn = dh / dt;
  }

  MoveDirection? direction;
  final bool moving = speed >= MotionConfig.movingSpeedMps;
  final bool turning =
      turn != null && turn.abs() >= MotionConfig.turningDegPerS && !moving;
  if (moving) {
    // Displacement in the robot frame at the end of the window.
    final double h = (b.headingDeg ?? 0) * math.pi / 180;
    final double fwd = d.x * math.cos(h) + d.y * math.sin(h);
    final double left = -d.x * math.sin(h) + d.y * math.cos(h);
    if (fwd.abs() >= left.abs()) {
      direction = fwd >= 0 ? MoveDirection.forward : MoveDirection.backward;
    } else {
      direction = left >= 0 ? MoveDirection.left : MoveDirection.right;
    }
  } else if (turning) {
    direction = (turn ?? 0) > 0 ? MoveDirection.left : MoveDirection.right;
  }

  final MotionKind kind = recovering
      ? MotionKind.recovering
      : moving
          ? MotionKind.moving
          : turning
              ? MotionKind.turning
              : MotionKind.staticBalance;
  return MotionState(kind, direction, speedMps: speed, turnDegPerS: turn);
}

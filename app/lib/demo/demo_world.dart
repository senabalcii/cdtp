import 'dart:math' as math;

import '../domain/task/test_task.dart';
import '../domain/vision/geometry.dart';
import '../domain/vision/marker_pose.dart';
import '../domain/vision/motion_tracker.dart';

/// What the demo robot and camera show at one moment (ADR-015).
class DemoScene {
  const DemoScene({
    required this.robot,
    required this.headingDeg,
    this.pitchDeg = 0,
    this.droppedBox,
    this.charging = false,
    this.tiltDeg = 0,
    this.state = 'balancing',
  });

  /// Robot marker centre, camera coordinates (x right, y down, z forward),
  /// metres.
  final Vec3 robot;

  /// Robot heading about the vertical; 0 = robot (and its front marker)
  /// facing the camera.
  final double headingDeg;

  /// Robot pitch (falls forward), degrees.
  final double pitchDeg;

  /// Where the box lies after it fell; null while it rides on the robot.
  final Vec3? droppedBox;

  final bool charging;
  final double tiltDeg;

  /// Robot state string as the robot sends it.
  final String state;

  /// Marker poses a perfect detector would report.
  Map<int, MarkerPose> observation() {
    final Mat3 r = DemoWorld.rotation(headingDeg, pitchDeg);
    final Vec3 box = droppedBox ?? robot + r * const Vec3(0, DemoWorld.boxAboveM, 0);
    return <int, MarkerPose>{
      MarkerIds.robot: MarkerPose(r, robot, 0.3),
      MarkerIds.station:
          MarkerPose(DemoWorld.rotation(0, 0), DemoWorld.stationMarker, 0.3),
      MarkerIds.box: MarkerPose(
          droppedBox == null ? r : DemoWorld.rotation(headingDeg, 0), box, 0.3),
    };
  }
}

/// Scripted robot for trying every screen without a robot or a camera
/// (simulator, rehearsal at home). Each task has a run that passes and one
/// that fails; positions are in camera coordinates and fed to the tracker
/// as if the markers had been detected.
class DemoWorld {
  DemoWorld({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  DateTime now() => _now();

  /// The next test runs its failing script (switch on S2).
  bool failNext = false;

  TaskKind? _task;
  ExpectedDirection? _direction;
  bool _fail = false;
  DateTime? _startedAt;

  TaskKind? get task => _task;

  // --- set-up ---------------------------------------------------------------

  /// Station marker on the dock, facing the camera.
  static const Vec3 stationMarker = Vec3(0.9, 0, 3.0);

  /// Robot marker when the robot is docked (calibration station point).
  static const Vec3 dock = Vec3(0.9, 0, 2.75);

  /// Box marker above the robot marker, metres.
  static const double boxAboveM = 0.20;

  /// Marker → camera rotation: upright marker facing the camera, turned by
  /// [headingDeg] about the vertical and pitched by [pitchDeg].
  static Mat3 rotation(double headingDeg, double pitchDeg) {
    const Mat3 facing = Mat3(<double>[1, 0, 0, 0, -1, 0, 0, 0, -1]);
    final Mat3 yaw = Mat3.rodrigues(Vec3(0, headingDeg * math.pi / 180, 0));
    final Mat3 pitch = Mat3.rodrigues(Vec3(pitchDeg * math.pi / 180, 0, 0));
    return yaw.mul(pitch).mul(facing);
  }

  // --- test lifecycle -------------------------------------------------------

  void beginTest(TaskKind task, ExpectedDirection? direction) {
    _task = task;
    _direction = direction;
    _fail = failNext;
    _startedAt = _now();
  }

  void endTest() {
    _task = null;
    _startedAt = null;
  }

  /// Scene now: the running test's script, or the robot docked.
  DemoScene sceneNow() {
    final DateTime? start = _startedAt;
    if (start == null) {
      return idle(_now().millisecondsSinceEpoch / 1000);
    }
    final double t = _now().difference(start).inMicroseconds / 1e6;
    return scene(_task, _direction, _fail, t);
  }

  static DemoScene idle(double clockS) => DemoScene(
        robot: dock,
        headingDeg: 0,
        tiltDeg: _wobble(clockS, 1.0),
      );

  /// Scene [t] seconds into a test of [task].
  static DemoScene scene(
      TaskKind? task, ExpectedDirection? direction, bool fail, double t) {
    switch (task) {
      case null:
        return idle(t);
      case TaskKind.staticBalance:
        return _g1(fail, t);
      case TaskKind.guidance:
        return _g2(direction ?? ExpectedDirection.forward, fail, t);
      case TaskKind.charging:
        return _g3(fail, t);
      case TaskKind.integrated:
        return _g4(fail, t);
    }
  }

  static double _wobble(double t, double amp) => amp * math.sin(t * 1.3);

  /// Piecewise linear interpolation over (time, value) keys.
  static Vec3 _path(double t, List<(double, Vec3)> keys) {
    if (t <= keys.first.$1) {
      return keys.first.$2;
    }
    for (int i = 1; i < keys.length; i++) {
      final (double t1, Vec3 p1) = keys[i];
      if (t <= t1) {
        final (double t0, Vec3 p0) = keys[i - 1];
        final double k = (t - t0) / (t1 - t0);
        return p0 + (p1 - p0) * k;
      }
    }
    return keys.last.$2;
  }

  // G1: stands still 32 s; failing run falls at 12 s.
  static DemoScene _g1(bool fail, double t) {
    if (fail && t >= 11) {
      final double k = math.min(1, t - 11);
      final bool down = t >= 12;
      return DemoScene(
        robot: dock + Vec3(0, 0.25 * k * k, 0),
        headingDeg: 0,
        pitchDeg: 80 * k * k,
        tiltDeg: down ? 78 : 12 + 40 * k,
        state: down ? 'fallen' : 'balancing',
      );
    }
    return DemoScene(robot: dock, headingDeg: 0, tiltDeg: _wobble(t, 1.2));
  }

  // G2: 1,00 m in the chosen direction from 2 s to 6 s, then stops; the
  // failing run goes the other way. Forward = towards the camera.
  static DemoScene _g2(ExpectedDirection direction, bool fail, double t) {
    final bool forward = (direction == ExpectedDirection.forward) != fail;
    final Vec3 end = dock + Vec3(0, 0, forward ? -1.0 : 1.0);
    final bool moving = t > 2 && t < 6;
    return DemoScene(
      robot: _path(t, <(double, Vec3)>[(2, dock), (6, end)]),
      headingDeg: 0,
      tiltDeg: moving ? 3 * math.sin(t * 2.1) + (forward ? 2 : -2) : _wobble(t, 1.0),
      state: moving ? 'moving' : 'balancing',
    );
  }

  // G3: backs 1,00 m into the dock (1,5–5,5 s); charging starts 1 s after
  // arrival, or 6,5 s after it in the failing run (Δ > 5 s).
  static DemoScene _g3(bool fail, double t) {
    final Vec3 start = dock + const Vec3(0, 0, -1.0);
    final double chargeAt = fail ? 12.0 : 6.5;
    final bool moving = t > 1.5 && t < 5.5;
    final bool charging = t >= chargeAt;
    return DemoScene(
      robot: _path(t, <(double, Vec3)>[(1.5, start), (5.5, dock)]),
      headingDeg: 0,
      charging: charging,
      tiltDeg: moving ? 3 * math.sin(t * 2.1) : _wobble(t, 1.0),
      state: charging
          ? 'charging'
          : moving
              ? 'moving'
              : t >= 5.5
                  ? 'docking'
                  : 'balancing',
    );
  }

  /// G4 target, where the robot waits with the box.
  static const Vec3 g4Target = Vec3(0, 0, 1.4);

  // G4: carries the box 0,80 m to the target (1,5–4,7 s), waits there,
  // turns 30° (11–12 s), drives to the dock (12–18 s), charges at 19 s.
  // The failing run drops the box at 8 s while waiting.
  static DemoScene _g4(bool fail, double t) {
    const Vec3 start = Vec3(0, 0, 2.2);
    final Vec3 p = _path(t, <(double, Vec3)>[
      (1.5, start),
      (4.7, g4Target),
      (12, g4Target),
      (18, dock),
    ]);
    final double heading = t <= 11 ? 0 : 30 * math.min(1, t - 11);
    final bool moving = (t > 1.5 && t < 4.7) || (t > 11 && t < 18);
    final bool charging = t >= 19;
    return DemoScene(
      robot: p,
      headingDeg: heading,
      droppedBox: fail && t >= 8 ? g4Target + const Vec3(0.4, 0.25, 0.1) : null,
      charging: charging,
      tiltDeg: moving ? 3 * math.sin(t * 2.1) : _wobble(t, 1.0),
      state: charging
          ? 'charging'
          : moving
              ? 'moving'
              : t >= 18
                  ? 'docking'
                  : 'balancing',
    );
  }
}

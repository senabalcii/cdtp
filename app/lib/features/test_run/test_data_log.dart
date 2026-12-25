import '../../data/robot/robot_messages.dart';
import '../../domain/evaluation/eval_input.dart';
import '../../domain/task/test_task.dart';
import '../../domain/vision/geometry.dart';
import '../../domain/vision/motion_tracker.dart';
import '../connection/robot_link_controller.dart';

/// Collects telemetry and robot events of one test with test-relative
/// times (MD-10), from [RobotLinkController] notifications.
class TestDataLog {
  TestDataLog(this.link);

  final RobotLinkController link;

  DateTime? _start;
  TelemetryMessage? _lastTelemetry;
  RobotEventMessage? _lastEvent;
  final List<TelemetrySample> telemetry = <TelemetrySample>[];
  final List<Duration> chargeStarts = <Duration>[];

  /// Starts a new log at [startedAt] (TestRun.startedAt).
  void begin(DateTime startedAt) {
    _start = startedAt;
    telemetry.clear();
    chargeStarts.clear();
    _lastTelemetry = link.lastTelemetry;
    _lastEvent = link.lastEvent;
    link.addListener(_onLink);
  }

  void end() {
    link.removeListener(_onLink);
    _start = null;
  }

  Duration? _phoneTime(int robotMs) {
    final DateTime? start = _start;
    final int? appMs = link.clockSync.robotToAppMs(robotMs);
    if (start == null || appMs == null) {
      return null;
    }
    return Duration(milliseconds: appMs - start.millisecondsSinceEpoch);
  }

  void _onLink() {
    final DateTime? start = _start;
    if (start == null) {
      return;
    }
    final TelemetryMessage? t = link.lastTelemetry;
    if (t != null && !identical(t, _lastTelemetry)) {
      _lastTelemetry = t;
      final DateTime? at = link.monitor.lastTelemetryAt;
      telemetry.add(TelemetrySample(
        (at ?? link.now).difference(start),
        tiltDeg: t.tiltDeg,
        charging: t.charging,
        fallenState: t.state == RobotNames.fallenState,
        robotTime: _phoneTime(t.robotTimeMs),
      ));
    }
    final RobotEventMessage? e = link.lastEvent;
    if (e != null && !identical(e, _lastEvent)) {
      _lastEvent = e;
      if (e.name == RobotNames.chargingStarted) {
        chargeStarts.add(_phoneTime(e.robotTimeMs) ?? link.now.difference(start));
      }
    }
  }
}

/// Builds the evaluation input of a finished [run] (MD-10).
EvalInput buildEvalInput({
  required TestRun run,
  required MotionTracker? tracker,
  required TestDataLog log,
  Vec3? stationPoint,
  PayloadDeclaration? declaration,
  Duration? now,
}) {
  final Duration end = now ?? run.elapsedAt(run.endedAt ?? run.startedAt);
  Duration? boxFallen;
  for (final TrackEvent e in tracker?.events ?? const <TrackEvent>[]) {
    if (e.kind == TrackEventKind.boxFallen) {
      boxFallen = e.t;
      break;
    }
  }
  final FloorFrame? floor = tracker?.floor;
  return EvalInput(
    task: run.task,
    direction: run.direction,
    end: end,
    camera: <CamSample>[
      for (final TrackSample s in tracker?.samples ?? const <TrackSample>[])
        CamSample(
          s.t,
          position: s.robotVisible ? s.position : null,
          headingDeg: s.headingDeg,
          heightM: s.height,
          tiltDeg: s.robotVisible ? s.tiltDeg : null,
          boxSeen: s.boxOffsetM != null,
        ),
    ],
    telemetry: List<TelemetrySample>.of(log.telemetry),
    chargeStarts: List<Duration>.of(log.chargeStarts),
    boxFallenAt: boxFallen,
    station: stationPoint == null || floor == null
        ? null
        : floor.toFloor(stationPoint),
    calibrated: run.calibrated,
    declaration: declaration,
  );
}

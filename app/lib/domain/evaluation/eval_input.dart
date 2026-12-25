import '../task/test_task.dart';
import '../vision/geometry.dart';

/// One camera sample for the evaluation: filtered floor position (T0) of
/// the robot marker, or null when it was not seen; heading and height for
/// [B] values and the T10 camera fallback; box change (T9) when seen.
class CamSample {
  const CamSample(
    this.t, {
    this.position,
    this.headingDeg,
    this.heightM,
    this.tiltDeg,
    this.boxSeen = false,
  });

  /// Test time (since "Testi Başlat").
  final Duration t;
  final Point2? position;
  final double? headingDeg;
  final double? heightM;

  /// Robot tilt measured by the camera, degrees (T10 camera fallback).
  final double? tiltDeg;
  final bool boxSeen;

  bool get visible => position != null;
}

/// One telemetry message: phone receive time (T11) and its values.
class TelemetrySample {
  const TelemetrySample(
    this.receivedAt, {
    required this.tiltDeg,
    this.charging,
    this.fallenState = false,
    this.robotTime,
  });

  /// Test time the message arrived on the phone.
  final Duration receivedAt;
  /// Null when the robot does not measure it (`NA`, ADR-016).
  final double? tiltDeg;
  final bool? charging;

  /// The robot reported a fall (`state`), T10.
  final bool fallenState;

  /// The message's own time on the phone clock (robot time converted with
  /// the clock sync), for the T8 fallback; null when unknown.
  final Duration? robotTime;

  /// Best time of the sample: robot time on the phone clock, else arrival.
  Duration get at => robotTime ?? receivedAt;
}

/// The user's answer on S5 (O2 "belirsiz").
enum PayloadDeclaration { onBoard, dropped }

/// Everything the evaluation needs about one finished test (MD-10).
class EvalInput {
  const EvalInput({
    required this.task,
    required this.end,
    this.direction,
    this.camera = const <CamSample>[],
    this.telemetry = const <TelemetrySample>[],
    this.chargeStarts = const <Duration>[],
    this.boxFallenAt,
    this.station,
    this.calibrated = true,
    this.declaration,
  });

  final TaskKind task;
  final ExpectedDirection? direction;

  /// Test time the test ended ("Testi Bitir" or automatic end).
  final Duration end;

  /// Camera samples in time order (all analysed frames, also invisible).
  final List<CamSample> camera;

  /// Telemetry in arrival order.
  final List<TelemetrySample> telemetry;

  /// Robot "charging started" events on the phone clock (T8), in order.
  final List<Duration> chargeStarts;

  /// T9 from the tracker: the box separated from the robot at this time.
  final Duration? boxFallenAt;

  /// T6 station point in floor coordinates; null when not calibrated.
  final Point2? station;

  /// A camera calibration existed (G1 can run without).
  final bool calibrated;

  /// S5 answer, only used when the box was "belirsiz".
  final PayloadDeclaration? declaration;
}

/// Tasks, start conditions and the test run record (MD-5).
/// Pure Dart: no Flutter imports, time is passed in.
library;

/// The four evaluated tasks (docs/task-criteria.md G1–G4).
enum TaskKind {
  /// G1 Statik Denge (Modül A · Ö1-1).
  staticBalance,

  /// G2 Robot Yönlendirmesi (Modül B · Ö1-2, Ö1-3).
  guidance,

  /// G3 Şarj Etme (Modül C · Ö3-3).
  charging,

  /// G4 Bütünleşik Görev (Modül E · Ö5).
  integrated;

  /// Camera scale is needed for the decision (all but G1).
  bool get needsCalibration => this != TaskKind.staticBalance;

  /// The station point (T6) is needed (G3, G4).
  bool get needsStation =>
      this == TaskKind.charging || this == TaskKind.integrated;

  /// The user chooses the expected direction before starting (G2).
  bool get needsDirection => this == TaskKind.guidance;
}

/// Expected direction for G2, chosen on S2 and written to the report.
enum ExpectedDirection { forward, backward }

/// What is known about the camera calibration (filled by MD-7).
class CalibrationStatus {
  const CalibrationStatus({this.calibratedAt, this.hasStation = false});

  /// No calibration yet.
  static const CalibrationStatus none = CalibrationStatus();

  /// When the calibration was saved; null when there is none.
  final DateTime? calibratedAt;

  /// Whether the station point (T6) was recorded during calibration.
  final bool hasStation;

  bool get isCalibrated => calibratedAt != null;
}

/// Camera state as far as starting a test is concerned (MD-6).
enum CameraCheck { ok, notReady, denied }

/// Why "Testi Başlat" is disabled, in the order the reasons are checked.
enum StartBlock {
  notConnected,
  noTask,
  cameraDenied,
  cameraNotReady,
  lowStorage,
  calibrationRequired,
  stationRequired,
  noDirection,
}

/// Returns the first reason the test cannot start, or null when it can.
///
/// [linkUsable] is true while telemetry is arriving (connected or weak).
StartBlock? startBlockFor({
  required bool linkUsable,
  required TaskKind? task,
  required ExpectedDirection? direction,
  required CalibrationStatus calibration,
  CameraCheck camera = CameraCheck.ok,
  bool storageOk = true,
}) {
  if (!linkUsable) {
    return StartBlock.notConnected;
  }
  if (task == null) {
    return StartBlock.noTask;
  }
  // Every task is recorded (O3), so the camera is needed for all of them.
  switch (camera) {
    case CameraCheck.denied:
      return StartBlock.cameraDenied;
    case CameraCheck.notReady:
      return StartBlock.cameraNotReady;
    case CameraCheck.ok:
      break;
  }
  if (!storageOk) {
    return StartBlock.lowStorage;
  }
  if (task.needsCalibration && !calibration.isCalibrated) {
    return StartBlock.calibrationRequired;
  }
  if (task.needsStation && !calibration.hasStation) {
    return StartBlock.stationRequired;
  }
  if (task.needsDirection && direction == null) {
    return StartBlock.noDirection;
  }
  return null;
}

/// One test, from "Testi Başlat" to "Testi Bitir". Immutable; [finish]
/// returns a new value. Evaluation (MD-10) and the sealed record (MD-11)
/// are built on top of it.
class TestRun {
  TestRun({
    required this.task,
    required this.startedAt,
    required this.calibrated,
    this.direction,
    this.endedAt,
  }) {
    if (task.needsDirection != (direction != null)) {
      throw ArgumentError.value(direction, 'direction',
          'is set exactly for the guidance task');
    }
  }

  final TaskKind task;

  /// Expected direction (G2 only).
  final ExpectedDirection? direction;

  /// Phone time when "Testi Başlat" was pressed.
  final DateTime startedAt;

  /// Phone time when the test ended; null while it runs.
  final DateTime? endedAt;

  /// Whether a camera calibration existed at start.
  final bool calibrated;

  bool get isRunning => endedAt == null;

  /// Time since start at [now]; frozen at the end once finished.
  /// Never negative, even if the clock steps back.
  Duration elapsedAt(DateTime now) {
    final Duration d = (endedAt ?? now).difference(startedAt);
    return d.isNegative ? Duration.zero : d;
  }

  /// Ends the run at [at]. Finishing twice keeps the first end.
  TestRun finish(DateTime at) => isRunning
      ? TestRun(
          task: task,
          direction: direction,
          startedAt: startedAt,
          endedAt: at.isBefore(startedAt) ? startedAt : at,
          calibrated: calibrated,
        )
      : this;
}

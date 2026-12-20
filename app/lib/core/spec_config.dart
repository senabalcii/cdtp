/// Numeric thresholds taken from the project specification
/// ("YTÜ EEF ÇDTP Teknik Şartname", v14, 24.09.2026).
///
/// Every threshold the app checks lives here and nowhere else, so that it
/// can be reviewed against the specification in one place and frozen before
/// the final evaluation (spec 4.1).
abstract final class SpecConfig {
  /// Telemetry rate the robot must deliver (spec 5.2, Ö4-1).
  static const double telemetryRateHz = 1.0;

  /// Expected interval between telemetry messages.
  static const Duration telemetryPeriod = Duration(seconds: 1);

  /// Silence after which the link is shown as weak (app choice, below the
  /// 2 s limit so the user is warned before the spec limit is hit).
  static const Duration linkWeakAfter = Duration(milliseconds: 1500);

  /// The connection must not drop for longer than this (spec 5.2).
  static const Duration linkLostAfter = Duration(seconds: 2);

  /// Tolerance on measured durations (spec 5.2).
  static const Duration durationTolerance = Duration(seconds: 2);

  /// Accepted travel distance for the guidance task, in metres (spec 5.2).
  static const double minDistanceM = 0.8;
  static const double maxDistanceM = 1.2;

  /// Static balance task: the robot must balance this long (spec 5.2, Ö1-1).
  static const Duration staticBalanceDuration = Duration(seconds: 30);

  /// Charging task: charging must be detected within this time after the
  /// robot reaches the dock (spec 4.3, 5.2, Ö3-3).
  static const Duration chargeStartWithin = Duration(seconds: 5);

  /// Tilt above which the UI highlights the value as a warning (app choice;
  /// matches the ±10° recovery test in Ö1-4).
  static const double tiltWarningDeg = 10.0;

  // --- Task evaluation (docs/task-criteria.md v2.4) -------------------------
  // [Ş] = from the specification, [U] = measurement definition (decides,
  // tuned after trials with Sena's approval). Text shown on S2b is built from
  // these values, never typed separately.

  /// G1: recording stops this long after start; 30–32 s is information only,
  /// to cover the ±2 s difference to the jury stopwatch.
  static const Duration staticBalanceRecordFor = Duration(seconds: 32);

  /// G2: after travelling, the robot must stand still this long [Ş].
  static const Duration guidanceStopHold = Duration(seconds: 3);

  /// G2: the test fails with "zaman aşımı" when it has not ended by then [U].
  static const Duration guidanceTimeout = Duration(seconds: 60);

  /// G3: charging must start within this time after test start [U].
  static const Duration chargingTimeout = Duration(seconds: 60);

  /// G4: charging must start within this time after test start [U].
  static const Duration integratedTimeout = Duration(seconds: 300);

  /// G4 A4: wait at the target without dropping the box (spec Ö5) [Ş].
  static const Duration targetWaitDuration = Duration(seconds: 5);

  /// T6/T7: the robot counts as docked within this distance of the
  /// recorded station point, in metres [U].
  static const double stationRadiusM = 0.20;

  /// T7: arrival radius around the final stop position, in metres [U].
  static const double arrivalRadiusM = 0.01;

  /// T1: the robot is still when it moves at most [stillRangeM] within
  /// a [stillWindow] window (camera only) [U].
  static const Duration stillWindow = Duration(seconds: 1);
  static const double stillRangeM = 0.03;

  /// T2: movement starts when the robot is this far from its start [U].
  static const double moveStartM = 0.10;

  /// T9: the box has fallen when its distance to the robot marker changes
  /// by more than this, in metres [U].
  static const double boxSeparationM = 0.20;

  /// T9: a change of more than this (up to [boxSeparationM]) is only a
  /// warning [B].
  static const double boxWarningM = 0.10;

  /// T0: camera positions are median-filtered over this window (an odd
  /// number of frames; 3 at 15 fps) [U].
  static const Duration positionMedianWindow = Duration(milliseconds: 200);

  /// T0: a position change larger than [jumpRejectM] from frame to frame
  /// counts only if it lasts at least [jumpRejectFor]; shorter jumps are
  /// ignored (detection glitches). Also used for T9 box changes [U].
  static const Duration jumpRejectFor = Duration(milliseconds: 300);
  static const double jumpRejectM = 0.10;

  /// T1: the still window must be covered by frames up to this close to
  /// its start, and no gap between seen frames inside may be longer than
  /// [markerLostAfter] [U].
  static const Duration stillCoverageGap = Duration(milliseconds: 250);

  /// O2: the box is "belirsiz" when its marker is out of view longer than
  /// this; the user then declares it on S5 [U].
  static const Duration boxUncertainAfter = Duration(seconds: 2);

  /// T10 camera fallback: the robot has fallen when its marker drops this
  /// far below its start height, in metres [U] (used by MD-10).
  static const double cameraFallDropM = 0.15;

  /// T10: the robot has fallen at this tilt, in degrees [U].
  static const double fallTiltDeg = 45.0;

  /// T12: the marker is lost after this long out of view [U].
  static const Duration markerLostAfter = Duration(seconds: 1);

  /// S4: "Testi Bitir" must be held this long (app choice, protects
  /// against accidental taps; MD-5).
  static const Duration finishHoldDuration = Duration(seconds: 1);

  /// Whether [distanceM] satisfies the guidance task distance rule.
  static bool isDistanceInRange(double distanceM) =>
      distanceM >= minDistanceM && distanceM <= maxDistanceM;
}

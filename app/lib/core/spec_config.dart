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

  /// Whether [distanceM] satisfies the guidance task distance rule.
  static bool isDistanceInRange(double distanceM) =>
      distanceM >= minDistanceM && distanceM <= maxDistanceM;
}

/// Live motion classification on S4 (MD-9). App choices, not
/// specification thresholds; tuned with labelled videos (criterion 4).
abstract final class MotionConfig {
  /// Window over which speed and turn rate are measured. Short enough that
  /// a change shows on screen within 0,5 s (MD-9 criterion 3).
  static const Duration window = Duration(milliseconds: 400);

  /// At least this speed (m/s, floor plane) counts as "Hareket ediyor".
  static const double movingSpeedMps = 0.05;

  /// At least this turn rate (°/s) counts as "Dönüyor".
  static const double turningDegPerS = 15.0;

  /// |tilt| above this (°) counts as "Toparlanıyor" (same as the S2 tilt
  /// warning, Ö1-4 ±10° recovery).
  static const double recoveringTiltDeg = 10.0;
}

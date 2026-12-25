import '../task/test_task.dart';
import '../vision/frame_analyzer.dart';
import '../vision/geometry.dart';
import '../vision/motion_tracker.dart';

/// Result of the S3 calibration (MD-7). Valid as long as the phone and the
/// station stay where they were.
class Calibration {
  const Calibration({
    required this.savedAt,
    required this.robotMarkerSizeM,
    required this.face,
    required this.horizontalFovDeg,
    this.stationPoint,
    this.stationMarker,
    this.verifiedDistanceM,
  });

  final DateTime savedAt;

  /// Measured side of the markers, metres. All markers are printed at the
  /// same size, so this one value is used for every one of them.
  final double robotMarkerSizeM;

  /// Robot face that carries the marker (ekip-talepleri M5).
  final MarkerFace face;

  /// Horizontal field of view of the analysis frames, degrees.
  final double horizontalFovDeg;

  /// T6: robot marker position (camera coordinates) with the robot docked.
  final Vec3? stationPoint;

  /// Station marker (ID 1) position at calibration, to notice later shifts
  /// of the station or the phone.
  final Vec3? stationMarker;

  /// Distance measured in the optional 1,00 m check.
  final double? verifiedDistanceM;

  bool get hasStation => stationPoint != null;

  MarkerSizes get sizes => MarkerSizes.uniform(robotMarkerSizeM);

  CalibrationStatus get status =>
      CalibrationStatus(calibratedAt: savedAt, hasStation: hasStation);

  /// Flat key → value form for the device storage (no JSON: the wire
  /// format stays in the robot adapter, ADR-008).
  Map<String, Object> toMap() => <String, Object>{
        'v': 1,
        'savedAt': savedAt.toIso8601String(),
        'robotMarkerSizeM': robotMarkerSizeM,
        'face': face.name,
        'horizontalFovDeg': horizontalFovDeg,
        if (stationPoint != null) 'stationPoint': _vec(stationPoint!),
        if (stationMarker != null) 'stationMarker': _vec(stationMarker!),
        if (verifiedDistanceM != null) 'verifiedDistanceM': verifiedDistanceM!,
      };

  /// Null when [m] is not a valid saved calibration.
  static Calibration? fromMap(Map<String, Object?>? m) {
    if (m == null || m['v'] != 1) {
      return null;
    }
    try {
      return Calibration(
        savedAt: DateTime.parse(m['savedAt']! as String),
        robotMarkerSizeM: (m['robotMarkerSizeM']! as num).toDouble(),
        face: MarkerFace.values.byName(m['face']! as String),
        horizontalFovDeg: (m['horizontalFovDeg']! as num).toDouble(),
        stationPoint: _readVec(m['stationPoint']),
        stationMarker: _readVec(m['stationMarker']),
        verifiedDistanceM: (m['verifiedDistanceM'] as num?)?.toDouble(),
      );
    } catch (_) {
      return null;
    }
  }

  static List<double> _vec(Vec3 v) => <double>[v.x, v.y, v.z];

  static Vec3? _readVec(Object? o) {
    if (o is! List || o.length != 3) {
      return null;
    }
    double d(Object? v) => v is num ? v.toDouble() : double.parse(v! as String);
    return Vec3(d(o[0]), d(o[1]), d(o[2]));
  }
}

/// Whether a 1,00 m check passes (S3 step 4: 0,95–1,05 m, ±0,05 m).
bool isVerificationOk(double measuredM) =>
    (measuredM - CalibrationLimits.verifyDistanceM).abs() <=
    CalibrationLimits.verifyToleranceM + 1e-9;

/// Calibration limits (MD-7, app choices).
abstract final class CalibrationLimits {
  /// Reference movement of the check step, metres.
  static const double verifyDistanceM = 1.0;

  /// Accepted error of the check step, metres.
  static const double verifyToleranceM = 0.05;

  /// Station marker shift after which the calibration is stale, metres.
  static const double stationShiftM = 0.05;

  /// Default marker side (ekip-talepleri M1), metres.
  static const double defaultMarkerSizeM = MarkerSizes.defaultSideM;

  /// Accepted marker side range in the size field, metres.
  static const double minMarkerSizeM = 0.03;
  static const double maxMarkerSizeM = 0.30;
}

/// Median of [points] per coordinate (robust station point from several
/// frames). [points] must not be empty.
Vec3 medianPoint(List<Vec3> points) {
  double med(Iterable<double> v) {
    final List<double> s = v.toList()..sort();
    final int n = s.length;
    return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
  }

  return Vec3(
    med(points.map((Vec3 p) => p.x)),
    med(points.map((Vec3 p) => p.y)),
    med(points.map((Vec3 p) => p.z)),
  );
}

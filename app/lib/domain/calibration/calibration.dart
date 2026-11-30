import 'dart:convert';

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

  /// Measured side of the robot marker (ID 0), metres.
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

  MarkerSizes get sizes => MarkerSizes(robot: robotMarkerSizeM);

  CalibrationStatus get status =>
      CalibrationStatus(calibratedAt: savedAt, hasStation: hasStation);

  Map<String, Object?> toJson() => <String, Object?>{
        'v': 1,
        'savedAt': savedAt.toIso8601String(),
        'robotMarkerSizeM': robotMarkerSizeM,
        'face': face.name,
        'horizontalFovDeg': horizontalFovDeg,
        if (stationPoint != null) 'stationPoint': _vec(stationPoint!),
        if (stationMarker != null) 'stationMarker': _vec(stationMarker!),
        if (verifiedDistanceM != null) 'verifiedDistanceM': verifiedDistanceM,
      };

  String encode() => jsonEncode(toJson());

  /// Null when [text] is not a valid saved calibration.
  static Calibration? decode(String? text) {
    if (text == null) {
      return null;
    }
    try {
      final Map<String, dynamic> j = jsonDecode(text) as Map<String, dynamic>;
      if (j['v'] != 1) {
        return null;
      }
      return Calibration(
        savedAt: DateTime.parse(j['savedAt'] as String),
        robotMarkerSizeM: (j['robotMarkerSizeM'] as num).toDouble(),
        face: MarkerFace.values.byName(j['face'] as String),
        horizontalFovDeg: (j['horizontalFovDeg'] as num).toDouble(),
        stationPoint: _readVec(j['stationPoint']),
        stationMarker: _readVec(j['stationMarker']),
        verifiedDistanceM: (j['verifiedDistanceM'] as num?)?.toDouble(),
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
    return Vec3((o[0] as num).toDouble(), (o[1] as num).toDouble(),
        (o[2] as num).toDouble());
  }
}

/// Whether a 1,00 m check passes (S3 step 4: 0,95–1,05 m, ±0,05 m).
bool isVerificationOk(double measuredM) =>
    (measuredM - CalibrationLimits.verifyDistanceM).abs() <=
    CalibrationLimits.verifyToleranceM;

/// Calibration limits (MD-7, app choices).
abstract final class CalibrationLimits {
  /// Reference movement of the check step, metres.
  static const double verifyDistanceM = 1.0;

  /// Accepted error of the check step, metres.
  static const double verifyToleranceM = 0.05;

  /// Station marker shift after which the calibration is stale, metres.
  static const double stationShiftM = 0.05;

  /// Default robot marker side (ekip-talepleri M1), metres.
  static const double defaultMarkerSizeM = 0.10;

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

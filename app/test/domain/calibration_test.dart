import 'package:cdtp_app/domain/calibration/calibration.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final Calibration full = Calibration(
    savedAt: DateTime(2026, 12, 1, 21, 40),
    robotMarkerSizeM: 0.098,
    face: MarkerFace.right,
    horizontalFovDeg: 67.5,
    stationPoint: const Vec3(0.4, 0.1, 2.1),
    stationMarker: const Vec3(0.45, -0.05, 2.15),
    verifiedDistanceM: 0.98,
  );

  test('round trip through JSON', () {
    final Calibration c = Calibration.fromMap(full.toMap())!;
    expect(c.savedAt, full.savedAt);
    expect(c.robotMarkerSizeM, 0.098);
    expect(c.face, MarkerFace.right);
    expect(c.horizontalFovDeg, 67.5);
    expect(c.stationPoint!.z, 2.1);
    expect(c.stationMarker!.x, 0.45);
    expect(c.verifiedDistanceM, 0.98);
    expect(c.status.isCalibrated, isTrue);
    expect(c.status.hasStation, isTrue);
    expect(c.sizes.robot, 0.098);
    // One measured side for every marker (all printed at the same size).
    expect(c.sizes.station, 0.098);
    expect(c.sizes.box, 0.098);
  });

  test('without station point: calibrated, no station', () {
    final Calibration c = Calibration(
      savedAt: DateTime(2026, 12, 1),
      robotMarkerSizeM: 0.1,
      face: MarkerFace.front,
      horizontalFovDeg: 65,
    );
    final Calibration back = Calibration.fromMap(c.toMap())!;
    expect(back.stationPoint, isNull);
    expect(back.verifiedDistanceM, isNull);
    expect(back.status.hasStation, isFalse);
    expect(back.status.isCalibrated, isTrue);
  });

  test('broken or foreign data is ignored', () {
    expect(Calibration.fromMap(null), isNull);
    expect(Calibration.fromMap(<String, Object?>{}), isNull);
    expect(Calibration.fromMap(<String, Object?>{'v': 2}), isNull);
    expect(Calibration.fromMap(<String, Object?>{'v': 1, 'savedAt': 'x'}),
        isNull);
    // Vectors stored as string lists (shared_preferences) are read back.
    final Map<String, Object?> asStored = <String, Object?>{
      ...full.toMap(),
      'stationPoint': <String>['0.4', '0.1', '2.1'],
    };
    expect(Calibration.fromMap(asStored)!.stationPoint!.z, 2.1);
  });

  test('1,00 m check accepts 0,95–1,05 m', () {
    expect(isVerificationOk(1.0), isTrue);
    expect(isVerificationOk(0.95), isTrue);
    expect(isVerificationOk(1.05), isTrue);
    expect(isVerificationOk(0.949), isFalse);
    expect(isVerificationOk(1.051), isFalse);
  });

  test('median point', () {
    final Vec3 m = medianPoint(const <Vec3>[
      Vec3(0, 0, 1),
      Vec3(0.1, 5, 1.1),
      Vec3(0.2, 0.1, 0.9),
    ]);
    expect(m.x, 0.1);
    expect(m.y, 0.1);
    expect(m.z, 1.0);
    expect(medianPoint(const <Vec3>[Vec3(0, 0, 0), Vec3(1, 1, 1)]).x, 0.5);
  });
}

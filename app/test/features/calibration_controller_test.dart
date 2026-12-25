import 'package:cdtp_app/data/calibration/calibration_store.dart';
import 'package:cdtp_app/domain/calibration/calibration.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:cdtp_app/features/calibration/calibration_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_camera.dart';
import '../support/marker_render.dart';
import '../support/sync_analyzers.dart';

void main() {
  final CameraIntrinsics k =
      CameraIntrinsics.fromFov(width: 640, height: 360, horizontalFovDeg: 60);
  const SceneMarker station = SceneMarker(1, 0.10, Vec3(0.45, 0.1, 2.0));

  GrayImage robotAt(double z, {bool withStation = false, double x = 0}) =>
      renderScene(640, 360, k, <SceneMarker>[
        SceneMarker(0, 0.10, Vec3(x, 0.1, z)),
        if (withStation) station,
      ], supersample: 2);

  late DateTime now;
  late FakeCameraService camera;
  late FakeDeviceServices device;
  late MemoryCalibrationStore store;
  late SyncAnalyzers analyzers;

  setUp(() {
    now = DateTime(2026, 12, 1, 21, 40);
    camera = FakeCameraService(now: () => now);
    device = FakeDeviceServices(fov: 68);
    store = MemoryCalibrationStore();
    analyzers = SyncAnalyzers();
  });

  CalibrationController fresh() => CalibrationController(
        camera: camera,
        device: device,
        store: store,
        analyzerFactory: analyzers.create,
        now: () => now,
      );

  // The scenes below use 10 cm markers, entered as in the size step.
  CalibrationController make() => fresh()..setMarkerSizeText('10');

  Future<void> frames(GrayImage img, int n) async {
    for (int i = 0; i < n; i++) {
      now = now.add(const Duration(milliseconds: 66));
      camera.streamFrame(gray: img);
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('start opens the stream and reads the lens field of view', () async {
    final CalibrationController c = make();
    await c.start();
    expect(camera.isStreaming, isTrue);
    expect(c.horizontalFovDeg, 68);
    expect(c.fovFromDevice, isTrue);
    c.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(camera.isStreaming, isFalse);
  });

  test('unknown field of view falls back to the default', () async {
    device.fov = null;
    final CalibrationController c = make();
    await c.start();
    expect(c.fovFromDevice, isFalse);
    expect(c.horizontalFovDeg, 65);
    c.dispose();
  });

  test('step 1 needs the robot marker in view', () async {
    final CalibrationController c = make();
    await c.start();
    expect(c.step, CalibrationStep.place);
    expect(c.canGoNext, isFalse);
    await frames(GrayImage.filled(640, 360, 150), 3);
    expect(c.robotSeen, isFalse);
    await frames(robotAt(1.5), 3);
    expect(c.robotSeen, isTrue);
    expect(c.canGoNext, isTrue);
    // Out of view for more than 1 s: not seen any more.
    now = now.add(const Duration(seconds: 2));
    expect(c.robotSeen, isFalse);
    c.dispose();
  });

  test('marker size: Turkish decimal, range check, analyser restarts',
      () async {
    final CalibrationController c = make();
    await c.start();
    await frames(robotAt(1.5), 3);
    expect(analyzers.created, 1);
    expect(c.setMarkerSizeText('abc'), isFalse);
    expect(c.setMarkerSizeText('2'), isFalse);
    expect(c.setMarkerSizeText('31'), isFalse);
    expect(c.markerSizeM, 0.10);
    expect(c.setMarkerSizeText('9,8'), isTrue);
    expect(c.markerSizeM, closeTo(0.098, 1e-12));
    await frames(robotAt(1.5), 3);
    expect(analyzers.created, 2);
    expect(analyzers.lastSizes!.robot, closeTo(0.098, 1e-12));
    expect(analyzers.lastFov, 68);
    c.dispose();
  });

  test('station point needs both markers; median of the docked robot',
      () async {
    final CalibrationController c = make();
    await c.start();
    await frames(robotAt(1.5), 4);
    expect(c.recordStation(), isFalse, reason: 'station marker not seen');
    await frames(robotAt(1.8, withStation: true, x: 0.2), 8);
    expect(c.stationSeen, isTrue);
    expect(c.recordStation(), isTrue);
    expect(c.hasStationPoint, isTrue);
    final Calibration saved = await c.save();
    expect((saved.stationPoint! - const Vec3(0.2, 0.1, 1.8)).length,
        lessThan(0.02));
    expect((saved.stationMarker! - station.position).length, lessThan(0.03));
    expect(store.value, same(saved));
    expect(saved.status.hasStation, isTrue);
    c.dispose();
  });

  test('1,00 m check measures the robot moving towards the camera',
      () async {
    final CalibrationController c = make();
    await c.start();
    await frames(robotAt(2.1), 8);
    expect(c.startVerify(), isTrue);
    expect(c.measuredM, 0);
    await frames(robotAt(1.6), 3);
    await frames(robotAt(1.1), 8);
    expect(c.measuredM, closeTo(1.0, 0.05));
    expect(isVerificationOk(c.measuredM!), isTrue);
    final Calibration saved = await c.save();
    expect(saved.verifiedDistanceM, closeTo(1.0, 0.05));
    expect(saved.face, MarkerFace.front);
    expect(saved.horizontalFovDeg, 68);
    c.dispose();
  });

  test('steps go forward and back; station may be skipped', () async {
    final CalibrationController c = make();
    await c.start();
    await frames(robotAt(1.5), 3);
    c.next();
    expect(c.step, CalibrationStep.size);
    c.next();
    expect(c.step, CalibrationStep.station);
    expect(c.canGoNext, isTrue);
    c.next();
    expect(c.step, CalibrationStep.verify);
    expect(c.canGoNext, isFalse);
    c.back();
    expect(c.step, CalibrationStep.station);
    final Calibration saved = await c.save();
    expect(saved.status.hasStation, isFalse);
    expect(saved.verifiedDistanceM, isNull);
    c.dispose();
  });

  test('station shift is measured against a calibration', () async {
    final CalibrationController c = make();
    await c.start();
    await frames(robotAt(1.8, withStation: true), 6);
    final Calibration cal = Calibration(
      savedAt: now,
      robotMarkerSizeM: 0.1,
      face: MarkerFace.front,
      horizontalFovDeg: 60,
      stationMarker: station.position + const Vec3(0.2, 0, 0),
    );
    expect(c.stationShift(cal), closeTo(0.2, 0.03));
    expect(stationStillValid(c.stationShift(cal)), isFalse);
    expect(stationStillValid(null), isTrue);
    c.dispose();
  });

  test('the size field starts at the printed 6 cm and applies to all markers',
      () async {
    final CalibrationController c = fresh();
    expect(c.markerSizeM, 0.06);
    await c.start();
    await frames(robotAt(1.5), 1);
    expect(analyzers.lastSizes!.robot, 0.06);
    expect(analyzers.lastSizes!.station, 0.06);
    expect(analyzers.lastSizes!.box, 0.06);
    c.dispose();
  });
}

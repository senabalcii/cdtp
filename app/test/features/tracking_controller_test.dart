import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:cdtp_app/features/test_run/tracking_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/marker_render.dart';
import '../support/marker_sizes.dart';
import '../support/sync_analyzers.dart';

void main() {
  final CameraIntrinsics k =
      CameraIntrinsics.fromFov(width: 480, height: 270, horizontalFovDeg: 60);
  final GrayImage withRobot = renderScene(480, 270, k,
      const <SceneMarker>[SceneMarker(0, 0.10, Vec3(0, 0, 1.2))]);
  final GrayImage empty = GrayImage.filled(480, 270, 150);
  final DateTime t0 = DateTime(2026, 12, 1);

  CameraFrame f(GrayImage? g) =>
      CameraFrame(receivedAt: t0, width: 480, height: 270, gray: g);

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  test('frames are tracked after the analyser has started', () async {
    final SyncAnalyzers s = SyncAnalyzers();
    final TrackingController c = TrackingController(analyzerFactory: s.create, sizes: tenCmSizes);
    c.begin();
    c.onFrame(f(withRobot), Duration.zero); // starts the analyser
    await flush();
    for (int i = 1; i <= 5; i++) {
      c.onFrame(f(withRobot), Duration(milliseconds: 66 * i));
      await flush();
    }
    expect(s.created, 1);
    expect(c.framesAnalysed, 5);
    expect(c.lastSample!.robotVisible, isTrue);
    expect(c.markerLost, isFalse);
    c.dispose();
    expect(s.closed, 1);
  });

  test('marker out of view for more than 1 s is reported, then clears',
      () async {
    final TrackingController c =
        TrackingController(analyzerFactory: SyncAnalyzers().create, sizes: tenCmSizes);
    c.begin();
    c.onFrame(f(withRobot), Duration.zero);
    await flush();
    c.onFrame(f(withRobot), const Duration(milliseconds: 66));
    await flush();
    for (int i = 2; i <= 20; i++) {
      c.onFrame(f(empty), Duration(milliseconds: 66 * i));
      await flush();
    }
    expect(c.markerLost, isTrue);
    expect(c.tracker.events.map((TrackEvent e) => e.kind),
        contains(TrackEventKind.markerLost));
    c.onFrame(f(withRobot), const Duration(milliseconds: 66 * 21));
    await flush();
    expect(c.markerLost, isFalse);
    c.dispose();
  });

  test('never seen: lost only after the first second of the test', () async {
    final TrackingController c =
        TrackingController(analyzerFactory: SyncAnalyzers().create, sizes: tenCmSizes);
    c.begin();
    c.onFrame(f(empty), Duration.zero);
    await flush();
    c.onFrame(f(empty), const Duration(milliseconds: 500));
    await flush();
    expect(c.markerLost, isFalse);
    c.onFrame(f(empty), const Duration(milliseconds: 1100));
    await flush();
    expect(c.markerLost, isTrue);
    c.dispose();
  });

  test('begin() forgets the previous test; frames before begin are ignored',
      () async {
    final TrackingController c =
        TrackingController(analyzerFactory: SyncAnalyzers().create, sizes: tenCmSizes);
    c.onFrame(f(withRobot), Duration.zero);
    await flush();
    expect(c.framesAnalysed, 0);
    c.begin();
    c.onFrame(f(withRobot), Duration.zero);
    await flush();
    c.onFrame(f(withRobot), const Duration(milliseconds: 66));
    await flush();
    expect(c.framesAnalysed, 1);
    c.end();
    expect(c.markerLost, isFalse);
    c.begin();
    expect(c.framesAnalysed, 0);
    expect(c.tracker.samples, isEmpty);
    c.dispose();
  });

  test('frames without luminance are skipped; a new size restarts', () async {
    final SyncAnalyzers s = SyncAnalyzers();
    final TrackingController c = TrackingController(analyzerFactory: s.create, sizes: tenCmSizes);
    c.begin();
    c.onFrame(f(null), Duration.zero);
    await flush();
    expect(s.created, 0);
    c.onFrame(f(withRobot), Duration.zero);
    await flush();
    c.onFrame(f(GrayImage.filled(320, 200, 100)), const Duration(milliseconds: 66));
    await flush();
    expect(s.created, 2);
    expect(s.closed, 1);
    c.dispose();
  });

  test('station marker moved since calibration is flagged', () async {
    final GrayImage withStation = renderScene(480, 270, k, const <SceneMarker>[
      SceneMarker(0, 0.10, Vec3(-0.2, 0, 1.2)),
      SceneMarker(1, 0.10, Vec3(0.25, 0, 1.3)),
    ]);
    final TrackingController c =
        TrackingController(analyzerFactory: SyncAnalyzers().create, sizes: tenCmSizes);
    c.configure(
      face: MarkerFace.front,
      sizes: tenCmSizes,
      horizontalFovDeg: 60,
      stationMarker: const Vec3(0.25, 0, 1.3),
    );
    c.begin();
    c.onFrame(f(withStation), Duration.zero);
    await flush();
    c.onFrame(f(withStation), const Duration(milliseconds: 66));
    await flush();
    expect(c.stationMoved, isFalse);
    c.end();
    c.configure(
      face: MarkerFace.front,
      sizes: tenCmSizes,
      horizontalFovDeg: 60,
      stationMarker: const Vec3(0.05, 0, 1.3),
    );
    c.begin();
    c.onFrame(f(withStation), Duration.zero);
    await flush();
    c.onFrame(f(withStation), const Duration(milliseconds: 66));
    await flush();
    expect(c.stationMoved, isTrue);
    c.dispose();
  });

  test('a dead worker is restarted; after a few tries S4 is told', () async {
    final SyncAnalyzers s = SyncAnalyzers();
    final TrackingController c = TrackingController(analyzerFactory: s.create, sizes: tenCmSizes);
    c.begin();
    c.onFrame(f(withRobot), Duration.zero);
    await flush();
    c.onFrame(f(withRobot), const Duration(milliseconds: 66));
    await flush();
    expect(c.framesAnalysed, 1);
    s.alive = false;
    for (int i = 2; i < 20; i++) {
      c.onFrame(f(withRobot), Duration(milliseconds: 66 * i));
      await flush();
    }
    expect(s.created, TrackingController.maxRestarts + 1);
    expect(c.analysisUnavailable, isTrue);
    c.begin();
    expect(c.analysisUnavailable, isFalse);
    c.dispose();
  });
}

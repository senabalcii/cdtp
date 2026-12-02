import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/calibration/calibration_store.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/domain/calibration/calibration.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:cdtp_app/features/calibration/calibration_screen.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:cdtp_app/features/dashboard/dashboard_screen.dart';
import 'package:cdtp_app/features/tasks/test_setup_controller.dart';
import 'package:cdtp_app/features/test_run/screen_awake.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_camera.dart';
import '../support/fake_robot.dart';
import '../support/marker_render.dart';
import '../support/sync_analyzers.dart';

const String _endpoint = 'ws://10.0.0.7:8765/telemetry';

class _NoAwake implements ScreenAwake {
  @override
  void enable() {}

  @override
  void disable() {}
}

void main() {
  final CameraIntrinsics k =
      CameraIntrinsics.fromFov(width: 640, height: 360, horizontalFovDeg: 60);
  final GrayImage robotOnly = renderScene(640, 360, k,
      const <SceneMarker>[SceneMarker(0, 0.10, Vec3(0, 0.1, 1.6))],
      supersample: 2);
  final GrayImage docked = renderScene(640, 360, k, const <SceneMarker>[
    SceneMarker(0, 0.10, Vec3(0.2, 0.1, 1.8)),
    SceneMarker(1, 0.10, Vec3(0.45, 0.1, 2.0)),
  ], supersample: 2);

  late FakeRobot robot;
  late RobotLinkController link;
  late TestSetupController setup;
  late FakeCameraService camera;
  late MemoryCalibrationStore store;

  Future<void> pumpDashboard(WidgetTester tester, {Calibration? saved}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    robot = FakeRobot();
    setup = TestSetupController();
    camera = FakeCameraService(now: () => tester.binding.clock.now());
    store = MemoryCalibrationStore(saved);
    link = RobotLinkController(
      connector: robot.connect,
      store: MemoryAddressStore(_endpoint),
      now: () => tester.binding.clock.now(),
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: DashboardScreen(
        controller: link,
        setup: setup,
        camera: camera,
        device: FakeDeviceServices(fov: 60),
        screenAwake: _NoAwake(),
        analyzerFactory: SyncAnalyzers().create,
        calibrationStore: store,
      ),
    ));
    link.connect(_endpoint);
    await tester.pump();
    await tester.pump();
    robot.last.telemetry(1);
    await tester.pump();
    await tester.pump();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    link.dispose();
    setup.dispose();
    camera.dispose();
  }

  Future<void> frames(WidgetTester tester, GrayImage img, int n) async {
    for (int i = 0; i < n; i++) {
      camera.streamFrame(gray: img);
      await tester.pump(const Duration(milliseconds: 66));
    }
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final Finder f = find.byKey(Key(key));
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await tester.pump();
  }

  testWidgets('S2 → S3 four steps → saved calibration enables G3',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    expect(find.textContaining('Kalibre edilmedi'), findsOneWidget);
    await tapKey(tester, 'calibrateButton');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(CalibrationScreen), findsOneWidget);
    expect(camera.isStreaming, isTrue);

    // Step 1
    expect(find.text('Robot üzerindeki işaretçiyi göremiyorum'), findsOneWidget);
    await frames(tester, robotOnly, 4);
    expect(find.text('İşaretçi bulundu ✓'), findsOneWidget);
    await tapKey(tester, 'calibrationNext');
    // Step 2
    expect(find.byKey(const Key('markerSizeField')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('markerSizeField')), 'x');
    await tester.pump();
    expect(find.textContaining('arası bir sayı girin'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('markerSizeField')), '10,0');
    await tester.pump();
    await tapKey(tester, 'calibrationNext');
    // Step 3
    expect(find.text('Atla'), findsOneWidget);
    await frames(tester, docked, 9);
    await tapKey(tester, 'recordStationButton');
    expect(find.byKey(const Key('stationRecorded')), findsOneWidget);
    expect(find.text('İleri'), findsOneWidget);
    await tapKey(tester, 'calibrationNext');
    // Step 4
    await tapKey(tester, 'calibrationSave');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(CalibrationScreen), findsNothing);
    expect(camera.isStreaming, isFalse);
    expect(store.value, isNotNull);
    expect(store.value!.status.hasStation, isTrue);
    expect(find.textContaining('Hazır (bugün'), findsOneWidget);
    setup.select(TaskKind.charging);
    expect(setup.blockFor(link.status), isNull);
    await finish(tester);
  });

  testWidgets('a saved calibration is loaded when S2 opens',
      (WidgetTester tester) async {
    await pumpDashboard(tester,
        saved: Calibration(
          savedAt: DateTime(2026, 11, 28, 10, 5),
          robotMarkerSizeM: 0.1,
          face: MarkerFace.front,
          horizontalFovDeg: 66,
        ));
    await tester.pump();
    expect(find.textContaining('Hazır (28.11 10:05)'), findsOneWidget);
    expect(find.textContaining('istasyon noktası yok'), findsOneWidget);
    setup.select(TaskKind.charging);
    expect(setup.blockFor(link.status), StartBlock.stationRequired);
    await finish(tester);
  });

  testWidgets('leaving S3 without saving keeps the old state',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    await tapKey(tester, 'calibrateButton');
    await tester.pump(const Duration(milliseconds: 600));
    final NavigatorState nav = tester.state(find.byType(Navigator));
    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(CalibrationScreen), findsNothing);
    expect(camera.isStreaming, isFalse);
    expect(store.value, isNull);
    expect(find.textContaining('Kalibre edilmedi'), findsOneWidget);
    await finish(tester);
  });
}

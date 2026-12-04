import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:cdtp_app/features/dashboard/dashboard_screen.dart';
import 'package:cdtp_app/features/tasks/test_setup_controller.dart';
import 'package:cdtp_app/features/result/payload_screen.dart';
import 'package:cdtp_app/features/result/result_screen.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:cdtp_app/features/test_run/screen_awake.dart';
import 'package:cdtp_app/features/test_run/tracking_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_camera.dart';
import '../support/fake_robot.dart';
import '../support/marker_render.dart';
import '../support/memory_records.dart';
import '../support/sync_analyzers.dart';

const String _endpoint = 'ws://10.0.0.7:8765/telemetry';

class _NoAwake implements ScreenAwake {
  @override
  void enable() {}

  @override
  void disable() {}
}

void main() {
  late FakeRobot robot;
  late RobotLinkController link;
  late TestSetupController setup;
  late FakeCameraService camera;
  late FakeDeviceServices device;
  late MemoryRecords records;

  Future<void> deliver(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> pumpDashboard(
    WidgetTester tester, {
    CameraStatus openResult = CameraStatus.ready,
    int? free = 10 * 1000 * 1000 * 1000,
    bool failStart = false,
    AnalyzerFactory? analyzerFactory,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    robot = FakeRobot();
    setup = TestSetupController();
    camera = FakeCameraService(
      openResult: openResult,
      failStart: failStart,
      now: () => tester.binding.clock.now(),
    );
    device = FakeDeviceServices(free: free);
    records = MemoryRecords();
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
        device: device,
        analyzerFactory: analyzerFactory,
        recordSink: records,
        screenAwake: _NoAwake(),
      ),
    ));
    link.connect(_endpoint);
    await deliver(tester);
    robot.last.telemetry(1);
    await deliver(tester);
    setup.select(TaskKind.staticBalance);
    await tester.pump();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    link.dispose();
    setup.dispose();
    camera.dispose();
  }

  String? reason(WidgetTester tester) {
    final Finder f = find.descendant(
        of: find.byKey(const Key('startButton')),
        matching: find.byKey(const Key('startBlockReason')));
    return f.evaluate().isEmpty ? null : tester.widget<Text>(f).data;
  }

  testWidgets('camera is opened on S2; ready camera allows start',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    expect(camera.openCalls, 1);
    expect(find.byKey(const Key('cameraNotice')), findsNothing);
    expect(reason(tester), isNull);
    await finish(tester);
    expect(camera.closeCalls, greaterThanOrEqualTo(1));
  });

  testWidgets('Raporlar tab lists the sealed reports, Test tab goes back',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    expect(find.byKey(const Key('startButton')), findsOneWidget);
    await tester.tap(find.byKey(const Key('reportsTab')));
    await settle(tester);
    expect(find.byKey(const Key('reportsView')), findsOneWidget);
    expect(find.byKey(const Key('startButton')), findsNothing);
    expect(find.widgetWithText(AppBar, 'Raporlar'), findsOneWidget);
    await tester.tap(find.byKey(const Key('testTab')));
    await tester.pump();
    expect(find.byKey(const Key('startButton')), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Ana Panel'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('permission refused: explanation, settings button, start blocked',
      (WidgetTester tester) async {
    await pumpDashboard(tester, openResult: CameraStatus.denied);
    expect(find.byKey(const Key('cameraNotice')), findsOneWidget);
    expect(find.text('Kamera izni gerekli'), findsOneWidget);
    expect(reason(tester), 'Kamera izni yok');
    await tester.tap(find.text('Ayarları aç'));
    await tester.pump();
    expect(device.settingsOpened, 1);
    // Back from the settings with permission granted.
    camera.openResult = CameraStatus.ready;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(reason(tester), 'Kamera izni yok');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byKey(const Key('cameraNotice')), findsNothing);
    expect(reason(tester), isNull);
    await finish(tester);
  });

  testWidgets('camera failure: retry button opens it again',
      (WidgetTester tester) async {
    await pumpDashboard(tester, openResult: CameraStatus.failed);
    expect(find.text('Kamera açılamadı'), findsOneWidget);
    expect(reason(tester), 'Kamera hazır değil');
    camera.openResult = CameraStatus.ready;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    expect(camera.openCalls, 2);
    expect(reason(tester), isNull);
    await finish(tester);
  });

  testWidgets('low storage blocks the start before the test',
      (WidgetTester tester) async {
    await pumpDashboard(tester, free: 200 * 1000 * 1000);
    expect(reason(tester), startsWith('Depolama yetersiz: en az '));
    await finish(tester);
  });

  testWidgets('unknown free storage does not block',
      (WidgetTester tester) async {
    await pumpDashboard(tester, free: null);
    expect(reason(tester), isNull);
    await finish(tester);
  });

  testWidgets('start records video, S4 shows the live preview, finish stops',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    await tester.tap(find.text('Testi Başlat'));
    await settle(tester);
    expect(find.byType(LiveTestScreen), findsOneWidget);
    expect(camera.isRecording, isTrue);
    expect(find.byKey(const Key('fakePreview')), findsOneWidget);
    expect(find.byKey(const Key('recordingErrorBanner')), findsNothing);
    // Going to the background while recording does not close the camera.
    final int closes = camera.closeCalls;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(camera.closeCalls, closes);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    final Offset button =
        tester.getCenter(find.byKey(const Key('finishButton')));
    final TestGesture g = await tester.startGesture(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 450));
    await g.up();
    await settle(tester);
    expect(find.byType(LiveTestScreen), findsNothing);
    expect(camera.isRecording, isFalse);
    expect(camera.stopCalls, 1);
    await finish(tester);
  });

  testWidgets('recording that fails to start: S4 banner, test keeps running',
      (WidgetTester tester) async {
    await pumpDashboard(tester, failStart: true);
    await tester.tap(find.text('Testi Başlat'));
    await settle(tester);
    expect(find.byType(LiveTestScreen), findsOneWidget);
    expect(find.byKey(const Key('recordingErrorBanner')), findsOneWidget);
    expect(find.textContaining('Video kaydı başlamadı'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<Text>(find.byKey(const Key('elapsed'))).data,
        startsWith('00:01'));
    await finish(tester);
  });

  testWidgets('background without a recording releases the camera',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    // A system dialog on top (inactive only) keeps the camera.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(camera.status, CameraStatus.ready);
    for (final AppLifecycleState s in <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(camera.status, CameraStatus.idle);
    expect(reason(tester), 'Kamera hazır değil');
    for (final AppLifecycleState s in <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(camera.status, CameraStatus.ready);
    expect(reason(tester), isNull);
    await finish(tester);
  });

  testWidgets('S4 shows "İşaretçi görünmüyor" after 1 s without the marker',
      (WidgetTester tester) async {
    final CameraIntrinsics k =
        CameraIntrinsics.fromFov(width: 480, height: 270, horizontalFovDeg: 60);
    final GrayImage seen = renderScene(480, 270, k,
        const <SceneMarker>[SceneMarker(0, 0.10, Vec3(0, 0, 1.2))]);
    final GrayImage empty = GrayImage.filled(480, 270, 150);
    await pumpDashboard(tester, analyzerFactory: SyncAnalyzers().create);
    await tester.tap(find.text('Testi Başlat'));
    await settle(tester);
    for (int i = 0; i < 5; i++) {
      camera.frame(gray: seen);
      await tester.pump(const Duration(milliseconds: 66));
    }
    expect(find.byKey(const Key('markerLostStrip')), findsNothing);
    for (int i = 0; i < 20; i++) {
      camera.frame(gray: empty);
      await tester.pump(const Duration(milliseconds: 66));
    }
    expect(find.byKey(const Key('markerLostStrip')), findsOneWidget);
    expect(find.text('İşaretçi görünmüyor'), findsOneWidget);
    camera.frame(gray: seen);
    await tester.pump(const Duration(milliseconds: 66));
    await tester.pump();
    expect(find.byKey(const Key('markerLostStrip')), findsNothing);
    await finish(tester);
  });

  Future<void> holdFinish(WidgetTester tester) async {
    final TestGesture g = await tester
        .startGesture(tester.getCenter(find.byKey(const Key('finishButton'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 450));
    await g.up();
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('MD-10: a finished test is evaluated and S6 shows the decision',
      (WidgetTester tester) async {
    final CameraIntrinsics k =
        CameraIntrinsics.fromFov(width: 480, height: 270, horizontalFovDeg: 60);
    final GrayImage withBox = renderScene(480, 270, k, const <SceneMarker>[
      SceneMarker(0, 0.10, Vec3(0, 0, 1.2)),
      SceneMarker(2, 0.06, Vec3(0, -0.13, 1.2)),
    ]);
    await pumpDashboard(tester, analyzerFactory: SyncAnalyzers().create);
    await tester.tap(find.text('Testi Başlat'));
    await settle(tester);
    for (int i = 0; i < 12; i++) {
      camera.frame(gray: withBox);
      await tester.pump(const Duration(milliseconds: 66));
    }
    await holdFinish(tester);
    expect(find.byType(LiveTestScreen), findsNothing);
    expect(find.byType(ResultScreen), findsOneWidget);
    // Ended by hand long before 30 s: KALDI.
    expect(tester.widget<Text>(find.byKey(const Key('decisionText'))).data,
        '✕ KALDI');
    expect(records.records, hasLength(1));
    expect(find.textContaining('mühürlü'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('MD-10: box marker never seen → S5 declaration → S6',
      (WidgetTester tester) async {
    final CameraIntrinsics k =
        CameraIntrinsics.fromFov(width: 480, height: 270, horizontalFovDeg: 60);
    final GrayImage robotOnly = renderScene(480, 270, k,
        const <SceneMarker>[SceneMarker(0, 0.10, Vec3(0, 0, 1.2))]);
    await pumpDashboard(tester, analyzerFactory: SyncAnalyzers().create);
    await tester.tap(find.text('Testi Başlat'));
    await settle(tester);
    for (int i = 0; i < 40; i++) {
      camera.frame(gray: robotOnly);
      await tester.pump(const Duration(milliseconds: 66));
    }
    await holdFinish(tester);
    expect(find.byType(PayloadScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('payload-onBoard')));
    await tester.pump();
    expect(find.byKey(const Key('payloadConfirmText')), findsOneWidget);
    await tester.tap(find.byKey(const Key('payloadConfirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.textContaining('kullanıcı beyanı'), findsWidgets);
    await finish(tester);
  });
}

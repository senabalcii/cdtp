// Shared set-up for the MD-6 acceptance tests (Tester, independent of the
// developer tests in test/features/). Criteria: docs/backlog.md MD-6.
// The camera plugin does not run in CI: S2 / S4 use the fake camera in
// test/support/fake_camera.dart; real-phone checks are in
// docs/test-plans/MD-6-manual.md.
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:cdtp_app/features/dashboard/dashboard_screen.dart';
import 'package:cdtp_app/features/tasks/test_setup_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_camera.dart';
import '../support/fake_robot.dart';
import 'md5_harness.dart' show FakeScreenAwake;

const String md6Endpoint = 'ws://10.0.0.7:8765/telemetry';

/// Fake camera whose stop fails after the recording ends (file not saved).
class StopFailsCamera extends FakeCameraService {
  StopFailsCamera({super.now});

  @override
  Future<String> stopRecording() async {
    await super.stopRecording();
    throw StateError('Dosya yazılamadı');
  }
}

/// Fake camera whose recording can be cut by the system mid-test.
class InterruptibleCamera extends FakeCameraService {
  InterruptibleCamera({super.now});

  bool interrupted = false;

  @override
  bool get isRecording => !interrupted && super.isRecording;

  /// The platform stopped the recording (e.g. storage full, camera taken).
  void interrupt() {
    interrupted = true;
    changed();
  }
}

/// S2 with the fake robot and the fake camera; time follows the test clock.
class Md6Harness {
  Md6Harness(this.tester);

  final WidgetTester tester;
  final FakeRobot robot = FakeRobot();
  late final RobotLinkController link;
  late final TestSetupController setup;
  late final FakeCameraService camera;
  late final FakeDeviceServices device;
  final FakeScreenAwake awake = FakeScreenAwake();
  int _seq = 0;

  DateTime get now => tester.binding.clock.now();

  Future<void> start({
    CameraStatus openResult = CameraStatus.ready,
    int? free = 10 * 1000 * 1000 * 1000,
    bool failStart = false,
    FakeCameraService Function(DateTime Function() now)? cameraFactory,
    TaskKind? task = TaskKind.staticBalance,
    ThemeData? theme,
    Size logicalSize = const Size(390, 844),
    double textScale = 1.0,
    bool connect = true,
  }) async {
    tester.view.physicalSize = logicalSize * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    camera = cameraFactory?.call(() => now) ??
        FakeCameraService(
          openResult: openResult,
          failStart: failStart,
          now: () => now,
        );
    camera.openResult = openResult;
    camera.failStart = failStart;
    device = FakeDeviceServices(free: free);
    setup = TestSetupController();
    link = RobotLinkController(
      connector: robot.connect,
      store: MemoryAddressStore(md6Endpoint),
      now: () => tester.binding.clock.now(),
    );
    await tester.pumpWidget(MaterialApp(
      theme: theme ?? AppTheme.light,
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: DashboardScreen(
        controller: link,
        setup: setup,
        camera: camera,
        device: device,
        screenAwake: awake,
      ),
    ));
    await deliver();
    if (connect) {
      link.connect(md6Endpoint);
      await deliver();
      send();
      await deliver();
    }
    if (task != null) {
      setup.select(task);
      await tester.pump();
    }
  }

  Future<void> deliver() async {
    await tester.pump();
    await tester.pump();
  }

  Future<void> settle() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  void send() {
    _seq++;
    robot.last.telemetry(_seq, tMs: _seq * 1000);
  }

  Future<void> lifecycle(AppLifecycleState state) async {
    tester.binding.handleAppLifecycleStateChanged(state);
    await deliver();
  }

  /// Advances [d] in 1 s steps with 1 Hz telemetry; [perSecond] fake
  /// frames are delivered evenly inside each second.
  Future<void> runFor(Duration d, {int perSecond = 0}) async {
    for (int s = 0; s < d.inSeconds; s++) {
      if (perSecond == 0) {
        await tester.pump(const Duration(seconds: 1));
      } else {
        final int stepUs = 1000000 ~/ perSecond;
        for (int i = 0; i < perSecond; i++) {
          await tester.pump(Duration(microseconds: stepUs));
          camera.frame();
        }
      }
      send();
      await deliver();
    }
  }

  Future<void> finish() async {
    await tester.pumpWidget(const SizedBox());
    link.dispose();
    setup.dispose();
    camera.dispose();
  }

  Finder get _startButton => find.descendant(
      of: find.byKey(const Key('startButton')),
      matching: find.byType(FilledButton));

  bool get startEnabled => tester.widget<FilledButton>(_startButton).enabled;

  String? get reason {
    final Finder f = find.descendant(
        of: find.byKey(const Key('startButton')),
        matching: find.byKey(const Key('startBlockReason')));
    return f.evaluate().isEmpty ? null : tester.widget<Text>(f).data;
  }

  /// Presses "Testi Başlat"; returns the press time.
  Future<DateTime> pressStart() async {
    final DateTime at = now;
    await tester.tap(_startButton);
    await settle();
    return at;
  }

  /// Holds "Testi Bitir" past the 1 s guard and waits for S2.
  Future<void> holdFinish() async {
    final Finder button = find.byKey(const Key('finishButton'));
    await tester.ensureVisible(button);
    await tester.pump();
    final TestGesture g = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 500));
    await g.up();
    await settle();
    await deliver();
  }
}

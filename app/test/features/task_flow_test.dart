import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:cdtp_app/features/dashboard/dashboard_screen.dart';
import 'package:cdtp_app/features/tasks/task_criteria_screen.dart';
import 'package:cdtp_app/features/tasks/test_setup_controller.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:cdtp_app/features/test_run/screen_awake.dart';
import 'package:cdtp_app/features/test_run/test_recorder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_robot.dart';

const String _endpoint = 'ws://10.0.0.7:8765/telemetry';

class _SpyRecorder implements TestRecorder {
  final List<TestRun> started = <TestRun>[];
  final List<TestRun> stopped = <TestRun>[];

  @override
  Future<void> start(TestRun run) async => started.add(run);

  @override
  Future<void> stop(TestRun run) async => stopped.add(run);
}

class _FakeAwake implements ScreenAwake {
  final List<String> calls = <String>[];

  @override
  void enable() => calls.add('on');

  @override
  void disable() => calls.add('off');
}

void main() {
  late FakeRobot robot;
  late RobotLinkController link;
  late TestSetupController setup;
  late _SpyRecorder recorder;
  late _FakeAwake awake;

  Future<void> deliver(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  Future<void> settleRoute(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> pumpDashboard(
    WidgetTester tester, {
    CalibrationStatus calibration = CalibrationStatus.none,
    bool telemetry = true,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    robot = FakeRobot();
    recorder = _SpyRecorder();
    awake = _FakeAwake();
    setup = TestSetupController(calibration: calibration);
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
        recorder: recorder,
        screenAwake: awake,
      ),
    ));
    link.connect(_endpoint);
    await deliver(tester);
    if (telemetry) {
      robot.last.telemetry(1);
      await deliver(tester);
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    link.dispose();
    setup.dispose();
  }

  bool startEnabled(WidgetTester tester) => tester
      .widget<FilledButton>(find.descendant(
          of: find.byKey(const Key('startButton')),
          matching: find.byType(FilledButton)))
      .enabled;

  String reasonText(WidgetTester tester) => tester
      .widget<Text>(find.descendant(
          of: find.byKey(const Key('startButton')),
          matching: find.byKey(const Key('startBlockReason'))))
      .data!;

  Future<void> tapCard(WidgetTester tester, TaskKind kind) async {
    final Finder card = find.byKey(Key('taskCard-${kind.name}'));
    await tester.ensureVisible(card);
    await tester.pump();
    await tester.tap(card);
    await tester.pump();
  }

  Future<void> scrollTo(WidgetTester tester, Finder target, TaskKind kind,
          {double delta = 200}) =>
      tester.scrollUntilVisible(target, delta,
          scrollable: find.descendant(
              of: find.byKey(Key('criteriaList-${kind.name}')),
              matching: find.byType(Scrollable)));

  testWidgets('S2 lists the four tasks with their pass condition',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    for (final String title in <String>[
      'Statik Denge',
      'Robot Yönlendirmesi',
      'Şarj Etme',
      'Bütünleşik Görev',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('≥ 30 s düşmeden dengede'), findsOneWidget);
    expect(find.byKey(const Key('criteriaLink')), findsOneWidget);
    expect(find.textContaining('Kalibre edilmedi'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('start is disabled with a reason until the robot is connected',
      (WidgetTester tester) async {
    await pumpDashboard(tester, telemetry: false);
    await tapCard(tester, TaskKind.staticBalance);
    expect(startEnabled(tester), isFalse);
    expect(reasonText(tester), 'Robot bağlı değil');
    robot.last.telemetry(1);
    await deliver(tester);
    expect(startEnabled(tester), isTrue);
    await finish(tester);
  });

  testWidgets('reasons: choose a task, calibration, direction, station',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    expect(reasonText(tester), 'Görev seçin');
    await tapCard(tester, TaskKind.guidance);
    expect(reasonText(tester), 'Kalibrasyon gerekli');
    await tapCard(tester, TaskKind.charging);
    expect(reasonText(tester), 'Kalibrasyon gerekli');
    await tapCard(tester, TaskKind.staticBalance);
    expect(startEnabled(tester), isTrue);
    expect(find.byKey(const Key('balanceNoCalibrationNote')), findsOneWidget);

    setup.setCalibration(
        CalibrationStatus(calibratedAt: tester.binding.clock.now()));
    await tester.pump();
    expect(find.byKey(const Key('balanceNoCalibrationNote')), findsNothing);
    tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
    await tester.pump();
    expect(find.textContaining('Hazır (bugün'), findsOneWidget);
    await tapCard(tester, TaskKind.integrated);
    expect(reasonText(tester), 'Kalibrasyonda istasyon noktası gerekli');
    await tapCard(tester, TaskKind.guidance);
    expect(reasonText(tester), 'Beklenen yönü seçin');
    expect(find.byKey(const Key('directionSelector')), findsOneWidget);
    await tester.tap(find.text('Geri'));
    await tester.pump();
    expect(setup.direction, ExpectedDirection.backward);
    expect(startEnabled(tester), isTrue);
    await finish(tester);
  });

  testWidgets('direction selector is shown only for guidance',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    expect(find.byKey(const Key('directionSelector')), findsNothing);
    await tapCard(tester, TaskKind.guidance);
    expect(find.byKey(const Key('directionSelector')), findsOneWidget);
    await tapCard(tester, TaskKind.staticBalance);
    expect(find.byKey(const Key('directionSelector')), findsNothing);
    await finish(tester);
  });

  testWidgets('start → S4 with stopwatch; short press does not finish; '
      'hold finishes and returns', (WidgetTester tester) async {
    await pumpDashboard(tester);
    await tapCard(tester, TaskKind.staticBalance);
    final DateTime pressedAt = tester.binding.clock.now();
    await tester.tap(find.text('Testi Başlat'));
    await settleRoute(tester);
    expect(find.byType(LiveTestScreen), findsOneWidget);
    expect(awake.calls, <String>['on']);
    expect(recorder.started, hasLength(1));
    expect(recorder.started.single.startedAt, pressedAt);
    expect(find.text('KAYIT'), findsOneWidget);
    expect(find.text('Statik Denge'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 650));
    // 0,6 s for the route + 0,65 s: truncated to 1,2 s.
    expect(tester.widget<Text>(find.byKey(const Key('elapsed'))).data,
        '00:01.2');

    // Back is blocked.
    final NavigatorState nav = tester.state(find.byType(Navigator));
    await nav.maybePop();
    await settleRoute(tester);
    expect(find.byType(LiveTestScreen), findsOneWidget);

    // Short press: no finish, bar empties.
    final Offset button =
        tester.getCenter(find.byKey(const Key('finishButton')));
    TestGesture g = await tester.startGesture(button);
    await tester.pump(const Duration(milliseconds: 500));
    await g.up();
    await tester.pump();
    expect(find.byType(LiveTestScreen), findsOneWidget);
    expect(recorder.stopped, isEmpty);
    expect(
        tester
            .widget<FractionallySizedBox>(
                find.byKey(const Key('finishProgress')))
            .widthFactor,
        0);

    // Full hold.
    g = await tester.startGesture(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(LiveTestScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 450));
    await g.up();
    await settleRoute(tester);
    expect(find.byType(LiveTestScreen), findsNothing);
    expect(recorder.stopped, hasLength(1));
    expect(recorder.stopped.single.isRunning, isFalse);
    expect(awake.calls, <String>['on', 'off']);
    expect(find.byKey(const Key('testFinishedSnack')), findsOneWidget);
    expect(find.textContaining('Test bitti · Statik Denge'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('guidance run carries the expected direction to S4',
      (WidgetTester tester) async {
    await pumpDashboard(tester,
        calibration: CalibrationStatus(calibratedAt: DateTime(2026, 11, 30)));
    await tapCard(tester, TaskKind.guidance);
    await tester.tap(find.text('İleri'));
    await tester.pump();
    await tester.tap(find.text('Testi Başlat'));
    await settleRoute(tester);
    expect(recorder.started.single.direction, ExpectedDirection.forward);
    // The next guidance test asks for the direction again.
    expect(setup.direction, isNull);
    expect(
        tester.widget<Text>(find.byKey(const Key('testTitle'))).data,
        'Robot Yönlendirmesi · İleri');
    await finish(tester);
  });

  testWidgets('S4 shows the link-lost banner and keeps the stopwatch running',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    await tapCard(tester, TaskKind.staticBalance);
    await tester.tap(find.text('Testi Başlat'));
    await settleRoute(tester);
    expect(find.byKey(const Key('linkLostBanner')), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('liveBattery'))).data,
        '82 %');
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const Key('linkLostBanner')), findsOneWidget);
    expect(find.text('Robot bağlantısı koptu – kayıt sürüyor'), findsOneWidget);
    expect(find.byType(LiveTestScreen), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('elapsed'))).data,
        startsWith('00:03'));
    await finish(tester);
  });

  testWidgets('S2b shows the selected task criteria and starts from there',
      (WidgetTester tester) async {
    await pumpDashboard(tester,
        calibration: CalibrationStatus(calibratedAt: DateTime(2026, 11, 30)));
    await tapCard(tester, TaskKind.guidance);
    await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('criteriaLink')));
    await settleRoute(tester);
    expect(find.byType(TaskCriteriaScreen), findsOneWidget);
    expect(find.text('Modül B · Ö1-2, Ö1-3'), findsOneWidget);
    await scrollTo(tester, find.text('0,80 – 1,20 m'), TaskKind.guidance);
    expect(find.text('0,80 – 1,20 m'), findsOneWidget);
    expect(find.text('Geçmek için hepsi sağlanmalı'), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('commonRules')),
        TaskKind.guidance);
    expect(find.text('Son konumda durma'), findsOneWidget);
    // No direction yet: start is disabled with the reason.
    final Finder start = find.byKey(const Key('criteriaStartButton')).first;
    expect(
        tester
            .widget<FilledButton>(find.descendant(
                of: start, matching: find.byType(FilledButton)))
            .enabled,
        isFalse);
    await scrollTo(tester, find.text('İleri'), TaskKind.guidance,
        delta: -200);
    await tester.tap(find.text('İleri'));
    await tester.pump();
    await tester.tap(find.text('Bu görevle testi başlat').first);
    await settleRoute(tester);
    await settleRoute(tester);
    expect(find.byType(LiveTestScreen), findsOneWidget);
    expect(recorder.started.single.task, TaskKind.guidance);
    await finish(tester);
  });

  testWidgets('S2b tabs switch between tasks', (WidgetTester tester) async {
    await pumpDashboard(tester);
    await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('criteriaLink')));
    await settleRoute(tester);
    expect(find.text('Statik Denge'), findsWidgets);
    await tester.ensureVisible(find.text('Bütünleşik'));
    await tester.pump();
    await tester.tap(find.text('Bütünleşik'));
    await settleRoute(tester);
    expect(find.byKey(const Key('taskNotice')), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('timeoutRow')),
        TaskKind.integrated);
    expect(find.textContaining('300 s içinde şarj'), findsOneWidget);
    await finish(tester);
  });
}

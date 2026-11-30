// Shared set-up for the MD-5 acceptance tests (Tester, independent of the
// developer tests in test/features/). Criteria: docs/backlog.md MD-5.
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:cdtp_app/features/dashboard/dashboard_screen.dart';
import 'package:cdtp_app/features/tasks/test_setup_controller.dart';
import 'package:cdtp_app/features/test_run/screen_awake.dart';
import 'package:cdtp_app/features/test_run/test_recorder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_robot.dart';

const String md5Endpoint = 'ws://10.0.0.7:8765/telemetry';

/// Calibrated, with the station point (T6) recorded.
final CalibrationStatus md5Full =
    CalibrationStatus(calibratedAt: DateTime(2026, 11, 30, 9), hasStation: true);

/// Calibrated, but without the station point.
final CalibrationStatus md5NoStation =
    CalibrationStatus(calibratedAt: DateTime(2026, 11, 30, 9));

/// Records every call with the time it happened.
class SpyRecorder implements TestRecorder {
  SpyRecorder(this._now);

  final DateTime Function() _now;
  final List<(TestRun, DateTime)> starts = <(TestRun, DateTime)>[];
  final List<(TestRun, DateTime)> stops = <(TestRun, DateTime)>[];

  @override
  Future<void> start(TestRun run) async => starts.add((run, _now()));

  @override
  Future<void> stop(TestRun run) async => stops.add((run, _now()));
}

/// Records wakelock calls instead of calling the platform plugin.
class FakeScreenAwake implements ScreenAwake {
  final List<String> calls = <String>[];

  @override
  void enable() => calls.add('on');

  @override
  void disable() => calls.add('off');
}

/// S2 on a fake robot; time follows the test clock.
class Md5Harness {
  Md5Harness(this.tester);

  final WidgetTester tester;
  final FakeRobot robot = FakeRobot();
  late final RobotLinkController link;
  late final TestSetupController setup;
  late final SpyRecorder recorder;
  int _seq = 0;

  DateTime get now => tester.binding.clock.now();

  Future<void> start({
    CalibrationStatus? calibration,
    bool connect = true,
    bool telemetry = true,
    ThemeData? theme,
    Size logicalSize = const Size(390, 844),
    double textScale = 1.0,
    ScreenAwake? screenAwake,
  }) async {
    tester.view.physicalSize = logicalSize * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    recorder = SpyRecorder(() => now);
    setup = TestSetupController(
        calibration: calibration ?? CalibrationStatus.none);
    link = RobotLinkController(
      connector: robot.connect,
      store: MemoryAddressStore(md5Endpoint),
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
        recorder: recorder,
        screenAwake: screenAwake ?? FakeScreenAwake(),
      ),
    ));
    if (connect) {
      link.connect(md5Endpoint);
      await deliver();
      if (telemetry) {
        send();
        await deliver();
      }
    }
  }

  /// Lets stream events reach the controller and the widgets rebuild.
  Future<void> deliver() async {
    await tester.pump();
    await tester.pump();
  }

  /// Lets a route transition finish.
  Future<void> settle() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// One telemetry frame on the current connection.
  void send({int percent = 82, bool charging = false, double tilt = -1.8}) {
    _seq++;
    robot.last.push(<String, Object?>{
      'type': 'telemetry',
      'seq': _seq,
      't_ms': _seq * 1000,
      'battery': <String, Object?>{'percent': percent, 'charging': charging},
      'tilt_deg': tilt,
    });
  }

  /// Advances [d] while the robot keeps sending 1 Hz telemetry.
  Future<void> runFor(Duration d) async {
    Duration left = d;
    const Duration step = Duration(milliseconds: 500);
    int i = 0;
    while (left > Duration.zero) {
      final Duration s = left < step ? left : step;
      await tester.pump(s);
      left -= s;
      if (i.isOdd) {
        send();
        await deliver();
      }
      i++;
    }
  }

  Future<void> finish() async {
    await tester.pumpWidget(const SizedBox());
    link.dispose();
    setup.dispose();
  }

  Finder _button(String key) => find.descendant(
      of: find.byKey(Key(key)), matching: find.byType(FilledButton));

  /// Whether the "Testi Başlat" (or S2b start) button is enabled.
  bool enabled([String key = 'startButton']) =>
      tester.widget<FilledButton>(_button(key).first).enabled;

  /// Text under the start button, or null when there is none.
  String? reason([String key = 'startButton']) {
    final Finder f = find.descendant(
        of: find.byKey(Key(key)).first,
        matching: find.byKey(const Key('startBlockReason')));
    return f.evaluate().isEmpty ? null : tester.widget<Text>(f).data;
  }

  Future<void> tapCard(TaskKind kind) async {
    final Finder card = find.byKey(Key('taskCard-${kind.name}'));
    // Cards below the fold are not built yet (lazy ListView): scroll from
    // the top until the card is visible.
    final Finder list = find.byType(Scrollable).first;
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(card, 80, scrollable: list);
    await tester.pump();
    await tester.tap(card);
    await tester.pump();
  }

  Future<void> chooseDirection(String label) async {
    final Finder f = find.descendant(
        of: find.byKey(const Key('directionSelector')).first,
        matching: find.text(label));
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await tester.pump();
  }

  /// Presses "Testi Başlat" and waits for S4.
  Future<DateTime> pressStart() async {
    final DateTime at = now;
    await tester.tap(_button('startButton'));
    await settle();
    return at;
  }

  String text(String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

  String get elapsed => text('elapsed');

  /// Holds "Testi Bitir" for [d], then releases.
  Future<void> hold(Duration d) async {
    final TestGesture g = await tester
        .startGesture(tester.getCenter(find.byKey(const Key('finishButton'))));
    await tester.pump();
    await tester.pump(d);
    await g.up();
    await tester.pump();
  }
}

/// Independent `mm:ss.d` (truncated) for expectations.
String md5Clock(Duration d) {
  final int tenths = d.inMilliseconds ~/ 100;
  final String mm = (tenths ~/ 600).toString().padLeft(2, '0');
  final String ss = ((tenths ~/ 10) % 60).toString().padLeft(2, '0');
  return '$mm:$ss.${tenths % 10}';
}

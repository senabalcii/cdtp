import 'package:cdtp_app/core/theme/app_colors.dart';
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:cdtp_app/features/dashboard/dashboard_screen.dart';
import 'package:cdtp_app/features/dashboard/live_status_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_robot.dart';

void main() {
  late FakeRobot robot;
  late RobotLinkController link;

  Future<void> deliver(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  Future<void> pumpDashboard(WidgetTester tester) async {
    robot = FakeRobot();
    link = RobotLinkController(
      connector: robot.connect,
      store: MemoryAddressStore('ws://10.0.0.7:8765/telemetry'),
      now: () => tester.binding.clock.now(),
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: DashboardScreen(controller: link),
    ));
    link.connect('ws://10.0.0.7:8765/telemetry');
    await deliver(tester);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    link.dispose();
  }

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  Color colorOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).style!.color!;

  testWidgets('shows battery, charging and tilt from telemetry',
      (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await pumpDashboard(tester);
    robot.last.telemetry(1, charging: true);
    await deliver(tester);
    expect(textOf(tester, 'batteryValue'), '82 %');
    expect(textOf(tester, 'tiltValue'), '-1,8°');
    expect(find.byKey(const Key('chargingIndicator')), findsOneWidget);
    expect(find.text('Şarj oluyor'), findsOneWidget);
    expect(find.byKey(const Key('tiltGauge')), findsOneWidget);
    expect(find.byKey(const Key('staleLabel')), findsNothing);
    expect(find.bySemanticsLabel('Eğim göstergesi, -1,8 derece'), findsOneWidget);
    await finish(tester);
    semantics.dispose();
  });

  testWidgets('each new telemetry updates the card within 200 ms',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    robot.last.telemetry(1);
    await deliver(tester);
    robot.last.push(<String, Object?>{
      'type': 'telemetry',
      'seq': 2,
      't_ms': 1000,
      'battery': <String, Object?>{'percent': 61, 'charging': false},
      'tilt_deg': 4.26,
    });
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(textOf(tester, 'batteryValue'), '61 %');
    expect(textOf(tester, 'tiltValue'), '4,3°');
    expect(find.byKey(const Key('chargingIndicator')), findsNothing);
    await finish(tester);
  });

  testWidgets('tilt above 10° is highlighted with icon and text',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    final StatusColors status = AppTheme.light.extension<StatusColors>()!;
    robot.last.push(<String, Object?>{
      'type': 'telemetry',
      'seq': 1,
      't_ms': 0,
      'battery': <String, Object?>{'percent': 50, 'charging': false},
      'tilt_deg': -12.5,
    });
    await deliver(tester);
    expect(find.byKey(const Key('tiltWarning')), findsOneWidget);
    expect(find.text('10° üzeri'), findsOneWidget);
    expect(colorOf(tester, 'tiltValue'), status.warning);
    await finish(tester);
  });

  testWidgets('after 2 s without data: grey values and "Bağlantı yok"',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    final StatusColors status = AppTheme.light.extension<StatusColors>()!;
    robot.last.telemetry(1, charging: true);
    await deliver(tester);
    await tester.pump(const Duration(milliseconds: 1900));
    expect(find.byKey(const Key('staleLabel')), findsNothing);

    await tester.pump(const Duration(milliseconds: 200)); // 2.1 s
    await tester.pump();
    expect(find.byKey(const Key('staleLabel')), findsOneWidget);
    expect(find.textContaining('Bağlantı yok'), findsOneWidget);
    expect(textOf(tester, 'batteryValue'), '82 %'); // last known value
    expect(colorOf(tester, 'batteryValue'), status.muted);
    expect(colorOf(tester, 'tiltValue'), status.muted);
    expect(find.byKey(const Key('chargingIndicator')), findsNothing);

    // Data comes back on the new connection: live again.
    await deliver(tester);
    robot.last.telemetry(4);
    await deliver(tester);
    expect(find.byKey(const Key('staleLabel')), findsNothing);
    await finish(tester);
  });

  testWidgets('before any data: dashes and no needle', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await pumpDashboard(tester);
    expect(textOf(tester, 'batteryValue'), '—');
    expect(textOf(tester, 'tiltValue'), '—');
    expect(find.bySemanticsLabel('Eğim göstergesi, veri yok'), findsOneWidget);
    await finish(tester);
    semantics.dispose();
  });

  testWidgets('figures are large (36 sp) for reading from 1.5 m',
      (WidgetTester tester) async {
    await pumpDashboard(tester);
    robot.last.telemetry(1);
    await deliver(tester);
    for (final String key in <String>['batteryValue', 'tiltValue']) {
      expect(tester.widget<Text>(find.byKey(Key(key))).style!.fontSize,
          LiveStatusCard.metricFontSize);
    }
    expect(LiveStatusCard.metricFontSize, greaterThanOrEqualTo(32));
    await finish(tester);
  });

  testWidgets('badge shows status and rate', (WidgetTester tester) async {
    await pumpDashboard(tester);
    robot.last.telemetry(1);
    await deliver(tester);
    await tester.pump(const Duration(seconds: 1));
    robot.last.telemetry(2);
    await deliver(tester);
    expect(find.text('Bağlı · 1,0 Hz'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('dark theme renders the card without overflow',
      (WidgetTester tester) async {
    robot = FakeRobot();
    link = RobotLinkController(
      connector: robot.connect,
      store: MemoryAddressStore(),
      now: () => tester.binding.clock.now(),
    );
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: DashboardScreen(controller: link),
    ));
    link.connect('ws://10.0.0.7:8765/telemetry');
    await deliver(tester);
    robot.last.telemetry(1, charging: true);
    await deliver(tester);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });
}

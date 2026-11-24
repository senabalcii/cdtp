import 'package:cdtp_app/app.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_robot.dart';

void main() {
  late FakeRobot robot;
  late RobotLinkController link;

  setUp(() {
    robot = FakeRobot();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    // The test binding's clock follows tester.pump(duration).
    link = RobotLinkController(
      connector: robot.connect,
      store: MemoryAddressStore('10.0.0.7'),
      now: () => tester.binding.clock.now(),
    );
    await tester.pumpWidget(
        CdtpApp(themeMode: ThemeMode.light, linkController: link));
    await deliver(tester);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    link.dispose();
  }

  /// Stream events reach the controller in a microtask after the frame of a
  /// bare pump(), so pump once more to draw what they changed.
  Future<void> deliver(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  String statusText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('statusLabel'))).data!;

  testWidgets('saved address is filled in', (WidgetTester tester) async {
    await pumpApp(tester);
    expect(
        tester
            .widget<TextField>(find.byKey(const Key('addressField')))
            .controller!
            .text,
        '10.0.0.7');
    await finish(tester);
  });

  testWidgets('Bağlan → Bağlanıyor → Bağlı with robot facts, then Devam',
      (WidgetTester tester) async {
    await pumpApp(tester);
    expect(find.text('Bağlan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('primaryButton')));
    await deliver(tester);
    expect(robot.uris.single.toString(), 'ws://10.0.0.7:8765/telemetry');
    expect(statusText(tester), 'Bağlanıyor…');
    expect(find.text('Bağlanıyor…'), findsNWidgets(2)); // badge + button

    robot.last
      ..hello()
      ..telemetry(1);
    await deliver(tester);
    await tester.pump(const Duration(seconds: 1));
    robot.last.telemetry(2);
    await deliver(tester);

    expect(statusText(tester), 'Bağlı');
    expect(find.text('team-07'), findsOneWidget);
    expect(find.text('0.3.1'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('rateValue'))).data,
        '1,0 Hz');
    expect(tester.widget<Text>(find.byKey(const Key('lostValue'))).data, '0');
    expect(find.text('Devam'), findsOneWidget);

    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('Ana Panel'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('dropout shows Zayıf, then Koptu, then recovers to Bağlı',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('primaryButton')));
    await deliver(tester);
    robot.last.telemetry(1);
    await deliver(tester);
    expect(statusText(tester), 'Bağlı');

    await tester.pump(const Duration(milliseconds: 1600));
    expect(statusText(tester), 'Zayıf – veri gecikiyor');
    await tester.pump(const Duration(milliseconds: 500));
    expect(statusText(tester), 'Koptu');
    expect(find.text('Devam'), findsNothing);

    await deliver(tester);
    robot.last.telemetry(4);
    await deliver(tester);
    expect(statusText(tester), 'Bağlı');
    expect(tester.widget<Text>(find.byKey(const Key('lostValue'))).data, '2');
    await finish(tester);
  });

  testWidgets('invalid address shows an error and does not connect',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('addressField')), '   ');
    await tester.tap(find.byKey(const Key('primaryButton')));
    await deliver(tester);
    expect(find.textContaining('Geçersiz adres'), findsOneWidget);
    expect(robot.attempts, 0);
    await finish(tester);
  });

  testWidgets('Bağlantıyı kes returns to the start state',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('primaryButton')));
    await deliver(tester);
    robot.last.telemetry(1);
    await deliver(tester);
    await tester.tap(find.text('Bağlantıyı kes'));
    await deliver(tester);
    expect(find.text('Bağlan'), findsOneWidget);
    expect(find.byKey(const Key('statusCard')), findsNothing);
    expect(robot.last.closed, isTrue);
    await finish(tester);
  });

  testWidgets('no motion controls exist on the screen (spec 5.1)',
      (WidgetTester tester) async {
    await pumpApp(tester);
    for (final String word in <String>['İleri', 'Geri', 'Sağa', 'Sola', 'Sür', 'Dur']) {
      expect(find.widgetWithText(ButtonStyleButton, word), findsNothing,
          reason: word);
    }
    await finish(tester);
  });
}

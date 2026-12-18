// MD-3 acceptance on the screens (S1, S2 placeholder): status with icon and
// text, rate and missing seq visible, touch targets, Turkish texts and no
// motion control (criteria 2, 4, 5).
import 'dart:io';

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

  Future<void> deliver(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  Future<void> pumpApp(WidgetTester tester) async {
    link = RobotLinkController(
      connector: robot.connect,
      store: MemoryAddressStore('ble://robot?id=ROBOT-4'),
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

  Future<void> tapConnect(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('primaryButton')));
    await deliver(tester);
  }

  /// Status card shows [label] together with [icon] (never colour alone).
  void expectStatus(WidgetTester tester, String label, IconData icon) {
    final Finder card = find.byKey(const Key('statusCard'));
    expect(tester.widget<Text>(find.byKey(const Key('statusLabel'))).data,
        label);
    expect(find.descendant(of: card, matching: find.byIcon(icon)),
        findsOneWidget,
        reason: label);
  }

  String value(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  /// No button anywhere on screen carries a motion word.
  void expectNoMotionControls(WidgetTester tester) {
    const List<String> words = <String>[
      'İleri',
      'Geri',
      'Sağ',
      'Sol',
      'Sür',
      'Dur',
      'Durdur',
      'Hareket',
      'Git',
      'Dön',
    ];
    final Iterable<Widget> buttons = tester.widgetList(find.byWidgetPredicate(
        (Widget w) =>
            w is ButtonStyleButton ||
            w is IconButton ||
            w is FloatingActionButton ||
            w is Slider ||
            (w is GestureDetector && w.onPanUpdate != null)));
    for (final Widget b in buttons) {
      final Finder texts =
          find.descendant(of: find.byWidget(b), matching: find.byType(Text));
      for (final Text t in tester.widgetList<Text>(texts)) {
        for (final String w in words) {
          expect(t.data ?? '', isNot(contains(w)), reason: 'button "${t.data}"');
        }
      }
    }
    expect(find.byType(Slider), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
  }

  testWidgets('K2: each status has its own icon and Turkish text',
      (WidgetTester tester) async {
    await pumpApp(tester);
    expect(find.byKey(const Key('statusCard')), findsNothing);
    await tapConnect(tester);
    expectStatus(tester, 'Bağlanıyor…', Icons.sync);

    robot.last
      ..hello()
      ..telemetry(1);
    await deliver(tester);
    expectStatus(tester, 'Bağlı', Icons.check_circle);

    await tester.pump(const Duration(milliseconds: 1600));
    expectStatus(tester, 'Zayıf – veri gecikiyor', Icons.warning_amber);

    await tester.pump(const Duration(milliseconds: 500));
    expectStatus(tester, 'Koptu', Icons.link_off);
    expect(find.text('Devam'), findsNothing);

    // Koptu stays while the app reconnects, until data comes back.
    await tester.pump(const Duration(seconds: 1));
    await deliver(tester);
    expectStatus(tester, 'Koptu', Icons.link_off);

    robot.last.telemetry(5);
    await deliver(tester);
    expectStatus(tester, 'Bağlı', Icons.check_circle);
    await finish(tester);
  });

  testWidgets('K2: unreachable robot shows the Turkish message and retries',
      (WidgetTester tester) async {
    robot.failNext = true;
    await pumpApp(tester);
    await tapConnect(tester);
    expect(
        find.text('Robota ulaşılamadı. Bluetooth açık mı, robot yakında mı?'),
        findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await deliver(tester);
    expect(robot.attempts, 2);
    robot.last.telemetry(1);
    await deliver(tester);
    expectStatus(tester, 'Bağlı', Icons.check_circle);
    // The error line fades out (InputDecorator animation).
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('ulaşılamadı'), findsNothing);
    await finish(tester);
  });

  testWidgets('K4: rate in Hz and missing seq count are visible',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await tapConnect(tester);
    expect(find.text('Veri sıklığı'), findsOneWidget);
    expect(find.text('Kayıp mesaj'), findsOneWidget);
    expect(value(tester, 'rateValue'), '—');
    expect(value(tester, 'lostValue'), '0');

    for (int seq = 1; seq <= 4; seq++) {
      robot.last.telemetry(seq);
      await deliver(tester);
      await tester.pump(const Duration(seconds: 1));
    }
    robot.last.telemetry(5);
    await deliver(tester);
    expect(value(tester, 'rateValue'), '1,0 Hz');
    expect(value(tester, 'lostValue'), '0');

    // seq 6, 7, 8 never arrive; the link itself stays healthy.
    await tester.pump(const Duration(seconds: 1));
    robot.last.telemetry(9);
    await deliver(tester);
    expect(value(tester, 'lostValue'), '3');

    // 2 Hz robot.
    for (int seq = 10; seq <= 30; seq++) {
      await tester.pump(const Duration(milliseconds: 500));
      robot.last.telemetry(seq);
      await deliver(tester);
    }
    expect(value(tester, 'rateValue'), '2,0 Hz');
    expect(value(tester, 'lostValue'), '3');

    robot.last.pushRaw('{"type": "telemetry", BROKEN');
    await deliver(tester);
    expect(find.text('Bozuk mesaj'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('touch targets: Bağlan/Devam 64 dp, Bağlantıyı kes ≥ 48 dp',
      (WidgetTester tester) async {
    await pumpApp(tester);
    expect(tester.getSize(find.byKey(const Key('primaryButton'))).height,
        greaterThanOrEqualTo(64));
    await tapConnect(tester);
    robot.last.telemetry(1);
    await deliver(tester);
    expect(find.text('Devam'), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('primaryButton'))).height,
        greaterThanOrEqualTo(64));
    final Size kes =
        tester.getSize(find.widgetWithText(TextButton, 'Bağlantıyı kes'));
    expect(kes.height, greaterThanOrEqualTo(48));
    expect(kes.width, greaterThanOrEqualTo(48));
    await finish(tester);
  });

  testWidgets('small phone (320×568): S1 scrolls, nothing overflows',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    expect(tester.takeException(), isNull);
    // The content is taller than this screen: scroll to the button first.
    await tester.ensureVisible(find.byKey(const Key('primaryButton')));
    await tester.pump();
    await tapConnect(tester);
    robot.last
      ..hello()
      ..telemetry(1);
    await deliver(tester);
    robot.last.pushRaw('bad');
    await deliver(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Devam'));
    await tester.pump();
    expect(find.text('Devam'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('K5: no motion control on S1 or S2 in any state',
      (WidgetTester tester) async {
    await pumpApp(tester);
    expectNoMotionControls(tester);
    await tapConnect(tester);
    expectNoMotionControls(tester);
    robot.last
      ..hello()
      ..telemetry(1);
    await deliver(tester);
    expectNoMotionControls(tester);
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('Ana Panel'), findsOneWidget);
    expectNoMotionControls(tester);
    // Dashboard follows the link: Koptu with icon.
    await tester.pump(const Duration(milliseconds: 2100));
    expect(find.textContaining('Koptu'), findsOneWidget);
    expect(find.byIcon(Icons.link_off), findsOneWidget);
    expectNoMotionControls(tester);

    // Everything the app sent during the whole session was ping.
    for (final FakeConnection c in robot.connections) {
      for (final Map<String, Object?> m in c.sentMessages) {
        expect(m['type'], 'ping');
        expect(m.keys.toSet(), <String>{'type', 't_ms'});
      }
    }
    await finish(tester);
  });

  test('K5: source guard — only the adapter ping reaches the socket', () {
    final List<File> files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    final Map<String, String> source = <String, String>{
      for (final File f in files) f.path.replaceAll(r'\', '/'): f.readAsStringSync(),
    };

    // Nothing writes to the robot over Bluetooth: the robot has no
    // characteristic for the app (ADR-016), so the ping goes nowhere.
    final List<String> writers = source.entries
        .where((MapEntry<String, String> e) =>
            e.value.contains('UniversalBle.write') ||
            e.value.contains('.sink.add('))
        .map((MapEntry<String, String> e) => e.key)
        .toList();
    expect(writers, isEmpty);

    // sendText is called in one place, with a ping.
    final RegExp call = RegExp(r'\.sendText\(\s*([^;]*)\)\s*;');
    final List<String> args = <String>[
      for (final MapEntry<String, String> e in source.entries)
        if (e.key != 'lib/data/robot/robot_connection.dart')
          for (final RegExpMatch m in call.allMatches(e.value)) m.group(1)!,
    ];
    expect(args, hasLength(1));
    expect(args.single, startsWith('_protocol.encodePing('));

    // The adapter interface can encode nothing but the ping (MD-17, ADR-008).
    final String protocol = source['lib/data/robot/robot_protocol.dart']!;
    final int start = protocol.indexOf('abstract class RobotProtocol');
    expect(start, isNot(-1));
    final String body = protocol.substring(start, protocol.indexOf('\n}', start));
    expect(RegExp(r'String encode').allMatches(body), hasLength(1));
    expect(body, contains('encodePing'));
  });
}

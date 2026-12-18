// MD-18 (ADR-016): the robot is picked from a Bluetooth LE scan; nothing
// is pre-selected; the choice is saved and used to connect.
import 'package:cdtp_app/app.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/data/robot/robot_scanner.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_robot.dart';
import '../support/fake_scanner.dart';

void main() {
  late FakeRobot robot;
  late MemoryAddressStore store;
  late FakeScanner scanner;
  late RobotLinkController link;

  setUp(() {
    robot = FakeRobot();
    store = MemoryAddressStore();
    scanner = FakeScanner(results: const <ScannedRobot>[
      ScannedRobot(id: 'AA:BB:CC:DD:EE:02', rssi: -80),
      ScannedRobot(id: 'AA:BB:CC:DD:EE:01', name: 'CDTP-Robot', rssi: -60),
    ]);
  });

  Future<void> deliver(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  Future<void> pumpApp(WidgetTester tester) async {
    link = RobotLinkController(
      connector: robot.connect,
      store: store,
      now: () => tester.binding.clock.now(),
    );
    await tester.pumpWidget(CdtpApp(
        themeMode: ThemeMode.light, linkController: link, scanner: scanner));
    await deliver(tester);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    link.dispose();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('settingsButton')));
    await tester.pumpAndSettle();
    expect(find.text('Bağlantı ayarları'), findsOneWidget);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pump();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  String text(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  testWidgets('first start: no robot chosen, Bağlan disabled',
      (WidgetTester tester) async {
    await pumpApp(tester);
    expect(text(tester, 'endpointText'), startsWith('Henüz seçilmedi'));
    final FilledButton connect =
        tester.widget<FilledButton>(find.byKey(const Key('primaryButton')));
    expect(connect.onPressed, isNull);
    expect(link.addressText, isEmpty);
    await openSettings(tester);
    expect(text(tester, 'selectedDevice'), 'Seçilmedi');
    await finish(tester);
  });

  testWidgets('saving without a robot shows an error and keeps the screen',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await tapKey(tester, 'saveButton');
    expect(find.byKey(const Key('deviceError')), findsOneWidget);
    expect(find.text('Bağlantı ayarları'), findsOneWidget);
    expect(store.value, isNull);
    await finish(tester);
  });

  testWidgets('scan lists robots (named first), pick one, save and connect',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await tapKey(tester, 'scanButton');
    expect(scanner.scans, <bool>[true]); // only the robot's service
    final Finder named = find.byKey(const Key('device-AA:BB:CC:DD:EE:01'));
    final Finder unnamed = find.byKey(const Key('device-AA:BB:CC:DD:EE:02'));
    expect(named, findsOneWidget);
    expect(unnamed, findsOneWidget);
    expect(tester.getTopLeft(named).dy, lessThan(tester.getTopLeft(unnamed).dy));
    expect(find.text('Adsız cihaz'), findsOneWidget);

    await tester.tap(named);
    await tester.pumpAndSettle();
    expect(text(tester, 'selectedDevice'), 'CDTP-Robot · AA:BB:CC:DD:EE:01');
    await tapKey(tester, 'saveButton');

    expect(find.text('Bağlantı ayarları'), findsNothing);
    expect(text(tester, 'endpointText'), 'CDTP-Robot · AA:BB:CC:DD:EE:01');
    expect(store.value, isNotNull);
    await tester.tap(find.byKey(const Key('primaryButton')));
    await deliver(tester);
    final Uri uri = robot.uris.single;
    expect(uri.scheme, 'ble');
    expect(uri.queryParameters['id'], 'AA:BB:CC:DD:EE:01');
    await finish(tester);
  });

  testWidgets('"show all devices" scans without the service filter',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await tapKey(tester, 'showAllDevices');
    await tapKey(tester, 'scanButton');
    expect(scanner.scans, <bool>[false]);
    await finish(tester);
  });

  testWidgets('Bluetooth off or no permission: message, no scan',
      (WidgetTester tester) async {
    scanner.problem = 'Bluetooth kapalı. Açıp tekrar deneyin.';
    await pumpApp(tester);
    await openSettings(tester);
    await tapKey(tester, 'scanButton');
    expect(text(tester, 'scanError'), 'Bluetooth kapalı. Açıp tekrar deneyin.');
    expect(scanner.scans, isEmpty);
    await finish(tester);
  });

  testWidgets('nothing found: says so', (WidgetTester tester) async {
    scanner.results = const <ScannedRobot>[];
    await pumpApp(tester);
    await openSettings(tester);
    await tapKey(tester, 'scanButton');
    expect(find.byKey(const Key('noDevices')), findsOneWidget);
    await finish(tester);
  });

  testWidgets('saved robot is shown when the settings open again',
      (WidgetTester tester) async {
    store = MemoryAddressStore('ble://robot?id=ROBOT-9&name=CDTP-Robot');
    await pumpApp(tester);
    expect(text(tester, 'endpointText'), 'CDTP-Robot · ROBOT-9');
    await openSettings(tester);
    expect(text(tester, 'selectedDevice'), 'CDTP-Robot · ROBOT-9');
    await finish(tester);
  });

  testWidgets('"Demo robotu kullan" saves the demo robot',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await tapKey(tester, 'demoButton');
    expect(find.text('Bağlantı ayarları'), findsNothing);
    expect(text(tester, 'endpointText'), 'Demo robot (uygulama içinde taklit)');
    expect(store.value, 'ble://demo');
    await finish(tester);
  });

  test('address cannot change while connected; invalid input is refused', () {
    final RobotLinkController c =
        RobotLinkController(connector: robot.connect, store: store);
    expect(c.setAddress('10.0.0.5:9000'), isFalse); // Wi-Fi is gone
    expect(c.setAddress('ble://robot'), isFalse); // no device id
    expect(c.setAddress('ble://robot?id=ROBOT-1'), isTrue);
    expect(c.connect(c.addressText), isTrue);
    expect(c.setAddress('ble://robot?id=ROBOT-2'), isFalse);
    expect(c.addressText, 'ble://robot?id=ROBOT-1');
    c.dispose();
  });
}

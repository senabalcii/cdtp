import 'package:cdtp_app/app.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_robot.dart';

void main() {
  late FakeRobot robot;
  late MemoryAddressStore store;
  late RobotLinkController link;

  setUp(() {
    robot = FakeRobot();
    store = MemoryAddressStore();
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
    await tester.pumpWidget(
        CdtpApp(themeMode: ThemeMode.light, linkController: link));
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

  String endpointText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('endpointText'))).data!;

  testWidgets('first start: no endpoint, Bağlan disabled, nothing pre-filled',
      (WidgetTester tester) async {
    await pumpApp(tester);
    expect(endpointText(tester), startsWith('Henüz girilmedi'));
    final FilledButton connect =
        tester.widget<FilledButton>(find.byKey(const Key('primaryButton')));
    expect(connect.onPressed, isNull);
    expect(link.addressText, isEmpty);

    await openSettings(tester);
    for (final String key in <String>['hostField', 'portField', 'pathField']) {
      expect(
          tester.widget<TextField>(find.byKey(Key(key))).controller!.text, '',
          reason: key);
    }
    await finish(tester);
  });

  testWidgets('enter host, port and path → saved, shown, used to connect',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await tester.enterText(find.byKey(const Key('hostField')), '10.0.0.5');
    await tester.enterText(find.byKey(const Key('portField')), '9000');
    await tester.enterText(find.byKey(const Key('pathField')), '/data');
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();

    expect(find.text('Robota Bağlan'), findsOneWidget);
    expect(endpointText(tester), 'ws://10.0.0.5:9000/data');
    expect(store.value, 'ws://10.0.0.5:9000/data');

    await tester.tap(find.byKey(const Key('primaryButton')));
    await deliver(tester);
    expect(robot.uris.single.toString(), 'ws://10.0.0.5:9000/data');
    await finish(tester);
  });

  testWidgets('empty path means the root', (WidgetTester tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await tester.enterText(find.byKey(const Key('hostField')), 'robot.local');
    await tester.enterText(find.byKey(const Key('portField')), '81');
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    expect(endpointText(tester), 'ws://robot.local:81/');
    await finish(tester);
  });

  testWidgets('invalid fields show errors and nothing is saved',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await tester.enterText(find.byKey(const Key('hostField')), 'a b');
    await tester.enterText(find.byKey(const Key('portField')), '70000');
    await tester.enterText(find.byKey(const Key('pathField')), '/x y');
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Geçersiz adres'), findsOneWidget);
    expect(find.textContaining('Port 1–65535'), findsOneWidget);
    expect(find.text('Yol boşluk içeremez.'), findsOneWidget);
    expect(find.text('Bağlantı ayarları'), findsOneWidget); // still open
    expect(store.value, isNull);

    await tester.enterText(find.byKey(const Key('hostField')), '');
    await tester.enterText(find.byKey(const Key('portField')), '');
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    expect(find.text('Adres gerekli.'), findsOneWidget);
    expect(store.value, isNull);
    await finish(tester);
  });

  testWidgets('saved endpoint is loaded and pre-filled in settings',
      (WidgetTester tester) async {
    store = MemoryAddressStore('ws://10.0.0.9:9001/t');
    await pumpApp(tester);
    expect(endpointText(tester), 'ws://10.0.0.9:9001/t');
    await openSettings(tester);
    expect(tester.widget<TextField>(find.byKey(const Key('hostField'))).controller!.text,
        '10.0.0.9');
    expect(tester.widget<TextField>(find.byKey(const Key('portField'))).controller!.text,
        '9001');
    expect(tester.widget<TextField>(find.byKey(const Key('pathField'))).controller!.text,
        '/t');
    await finish(tester);
  });

  testWidgets('an invalid stored value is ignored (e.g. old version without port)',
      (WidgetTester tester) async {
    store = MemoryAddressStore('192.168.4.1');
    await pumpApp(tester);
    expect(endpointText(tester), startsWith('Henüz girilmedi'));
    expect(link.hasEndpoint, isFalse);
    await finish(tester);
  });

  testWidgets('settings cannot be opened while connected',
      (WidgetTester tester) async {
    store = MemoryAddressStore('ws://10.0.0.9:9001/t');
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('primaryButton')));
    await deliver(tester);
    final IconButton gear =
        tester.widget<IconButton>(find.byKey(const Key('settingsButton')));
    expect(gear.onPressed, isNull);
    expect(link.setAddress('10.0.0.1:1'), isFalse);
    await finish(tester);
  });

  test('controller: setAddress validates and stores', () async {
    final MemoryAddressStore s = MemoryAddressStore();
    final RobotLinkController c =
        RobotLinkController(connector: FakeRobot().connect, store: s);
    expect(c.hasEndpoint, isFalse);
    expect(c.setAddress('10.0.0.5'), isFalse); // no port, no default
    expect(c.errorText, isNotNull);
    expect(c.setAddress('10.0.0.5:9000/x'), isTrue);
    expect(c.addressText, 'ws://10.0.0.5:9000/x');
    expect(c.hasEndpoint, isTrue);
    expect(c.errorText, isNull);
    await Future<void>.delayed(Duration.zero);
    expect(s.value, 'ws://10.0.0.5:9000/x');
    c.dispose();
  });
}

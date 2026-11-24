// MD-3 acceptance, criterion 1: the robot address can be entered and is
// remembered (default 192.168.4.1:8765).
import 'dart:async';

import 'package:cdtp_app/app.dart';
import 'package:cdtp_app/core/robot_config.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_robot.dart';

/// Store whose first load answers only when the test says so.
class SlowStore implements AddressStore {
  final Completer<String?> loaded = Completer<String?>();
  String? saved;

  @override
  Future<String?> load() => loaded.future;

  @override
  Future<void> save(String address) async {
    saved = address;
  }
}

void main() {
  group('address forms', () {
    const Map<String, String> valid = <String, String>{
      '192.168.4.1': 'ws://192.168.4.1:8765/telemetry',
      '  192.168.4.1  ': 'ws://192.168.4.1:8765/telemetry',
      '192.168.4.1:8765': 'ws://192.168.4.1:8765/telemetry',
      '10.0.0.5:9000': 'ws://10.0.0.5:9000/telemetry',
      'robot.local': 'ws://robot.local:8765/telemetry',
      'ws://192.168.4.1': 'ws://192.168.4.1:8765/telemetry',
      'ws://192.168.4.1/': 'ws://192.168.4.1:8765/telemetry',
      'ws://192.168.4.1:8765/telemetry': 'ws://192.168.4.1:8765/telemetry',
      'ws://10.0.0.2:8000/other': 'ws://10.0.0.2:8000/other',
      'wss://robot.example:8443/telemetry': 'wss://robot.example:8443/telemetry',
    };
    for (final MapEntry<String, String> e in valid.entries) {
      test('"${e.key}" → ${e.value}', () {
        expect(parseRobotAddress(e.key).toString(), e.value);
      });
    }

    const List<String> invalid = <String>[
      '',
      '   ',
      'http://192.168.4.1',
      'https://192.168.4.1',
      '192.168.4.1:port',
      ':8765',
      'ws://',
      '-robot',
      'robot adı',
      'robot_1',
      '192.168.4.1 8765',
    ];
    for (final String input in invalid) {
      test('"$input" is rejected', () {
        expect(parseRobotAddress(input), isNull);
      });
    }

    test('default is 192.168.4.1:8765', () {
      expect(RobotConfig.defaultHost, '192.168.4.1');
      expect(RobotConfig.defaultPort, 8765);
      expect(RobotLinkController(store: MemoryAddressStore()).addressText,
          '192.168.4.1');
    });

    test('short form shown back to the user', () {
      expect(formatRobotAddress(parseRobotAddress('192.168.4.1')!),
          '192.168.4.1');
      expect(formatRobotAddress(parseRobotAddress('10.0.0.5:9000')!),
          'ws://10.0.0.5:9000/telemetry');
    });
  });

  group('device storage (SharedPreferences)', () {
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('nothing saved → null', () async {
      expect(await const SharedPreferencesAddressStore().load(), isNull);
    });

    test('save then load (as after an app restart)', () async {
      await const SharedPreferencesAddressStore().save('10.0.0.9:9001');
      expect(await const SharedPreferencesAddressStore().load(),
          '10.0.0.9:9001');
      await const SharedPreferencesAddressStore().save('192.168.4.1');
      expect(await const SharedPreferencesAddressStore().load(), '192.168.4.1');
    });
  });

  group('S1 address field', () {
    late FakeRobot robot;

    setUp(() {
      robot = FakeRobot();
    });

    Future<void> deliver(WidgetTester tester) async {
      await tester.pump();
      await tester.pump();
    }

    String fieldText(WidgetTester tester) => tester
        .widget<TextField>(find.byKey(const Key('addressField')))
        .controller!
        .text;

    Future<RobotLinkController> start(
        WidgetTester tester, AddressStore store) async {
      final RobotLinkController link = RobotLinkController(
        connector: robot.connect,
        store: store,
        now: () => tester.binding.clock.now(),
      );
      await tester.pumpWidget(
          CdtpApp(themeMode: ThemeMode.light, linkController: link));
      await deliver(tester);
      return link;
    }

    Future<void> stop(WidgetTester tester, RobotLinkController link) async {
      await tester.pumpWidget(const SizedBox());
      link.dispose();
    }

    testWidgets('first start: field shows 192.168.4.1 and connects to :8765',
        (WidgetTester tester) async {
      final RobotLinkController link = await start(tester, MemoryAddressStore());
      expect(fieldText(tester), '192.168.4.1');
      await tester.tap(find.byKey(const Key('primaryButton')));
      await deliver(tester);
      expect(robot.uris.single.toString(), 'ws://192.168.4.1:8765/telemetry');
      await stop(tester, link);
    });

    testWidgets('typed address is used, saved and shown after a restart',
        (WidgetTester tester) async {
      final MemoryAddressStore store = MemoryAddressStore();
      RobotLinkController link = await start(tester, store);
      await tester.enterText(
          find.byKey(const Key('addressField')), ' 10.0.0.9:9001 ');
      await tester.tap(find.byKey(const Key('primaryButton')));
      await deliver(tester);
      expect(robot.uris.single.toString(), 'ws://10.0.0.9:9001/telemetry');
      expect(store.value, '10.0.0.9:9001');
      await stop(tester, link);

      // "Restart": new controller and app on the same storage.
      link = await start(tester, store);
      expect(fieldText(tester), '10.0.0.9:9001');
      await tester.tap(find.byKey(const Key('primaryButton')));
      await deliver(tester);
      expect(robot.uris.last.toString(), 'ws://10.0.0.9:9001/telemetry');
      await stop(tester, link);
    });

    testWidgets('a slow load does not overwrite what the user already typed',
        (WidgetTester tester) async {
      final SlowStore store = SlowStore();
      final RobotLinkController link = await start(tester, store);
      await tester.enterText(
          find.byKey(const Key('addressField')), '10.1.1.1');
      store.loaded.complete('10.0.0.7');
      await deliver(tester);
      expect(fieldText(tester), '10.1.1.1');
      await tester.tap(find.byKey(const Key('primaryButton')));
      await deliver(tester);
      expect(robot.uris.single.toString(), 'ws://10.1.1.1:8765/telemetry');
      expect(store.saved, '10.1.1.1');
      await stop(tester, link);
    });

    testWidgets('invalid address: Turkish message, nothing saved, no connect',
        (WidgetTester tester) async {
      final MemoryAddressStore store = MemoryAddressStore('10.0.0.7');
      final RobotLinkController link = await start(tester, store);
      await tester.enterText(
          find.byKey(const Key('addressField')), 'http://10.0.0.8');
      await tester.tap(find.byKey(const Key('primaryButton')));
      await deliver(tester);
      expect(find.textContaining('Geçersiz adres'), findsOneWidget);
      expect(robot.attempts, 0);
      expect(store.value, '10.0.0.7');
      await stop(tester, link);
    });

    testWidgets('address field is locked while connected',
        (WidgetTester tester) async {
      final RobotLinkController link = await start(tester, MemoryAddressStore());
      await tester.tap(find.byKey(const Key('primaryButton')));
      await deliver(tester);
      expect(
          tester
              .widget<TextField>(find.byKey(const Key('addressField')))
              .enabled,
          isFalse);
      await stop(tester, link);
    });
  });
}

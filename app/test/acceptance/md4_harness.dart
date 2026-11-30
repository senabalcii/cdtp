// Shared set-up for the MD-4 acceptance tests (Tester, independent of the
// developer tests in test/features/).
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:cdtp_app/features/dashboard/dashboard_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_robot.dart';

const String md4Endpoint = 'ws://10.0.0.7:8765/telemetry';

/// Dashboard on a fake robot, with time following the test clock.
class Md4Harness {
  Md4Harness(this.tester);

  final WidgetTester tester;
  final FakeRobot robot = FakeRobot();
  late final RobotLinkController link;

  DateTime get now => tester.binding.clock.now();

  /// Pumps S2 with [theme]; optionally a small screen and a text scale.
  Future<void> start({
    ThemeData? theme,
    Size? logicalSize,
    double textScale = 1.0,
  }) async {
    if (logicalSize != null) {
      tester.view.physicalSize = logicalSize * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }
    link = RobotLinkController(
      connector: robot.connect,
      store: MemoryAddressStore(md4Endpoint),
      now: () => tester.binding.clock.now(),
    );
    await tester.pumpWidget(MaterialApp(
      theme: theme ?? AppTheme.light,
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: DashboardScreen(controller: link),
    ));
    link.connect(md4Endpoint);
    await deliver();
  }

  /// Lets stream events reach the controller and the widgets rebuild.
  Future<void> deliver() async {
    await tester.pump();
    await tester.pump();
  }

  /// Sends one telemetry frame on the current connection.
  void send({
    required int seq,
    int percent = 82,
    bool charging = false,
    double tilt = -1.8,
  }) {
    robot.last.push(<String, Object?>{
      'type': 'telemetry',
      'seq': seq,
      't_ms': seq * 1000,
      'battery': <String, Object?>{'percent': percent, 'charging': charging},
      'tilt_deg': tilt,
    });
  }

  Future<void> finish() async {
    await tester.pumpWidget(const SizedBox());
    link.dispose();
  }

  Text text(String key) => tester.widget<Text>(find.byKey(Key(key)));

  String value(String key) => text(key).data!;

  Color color(String key) => text(key).style!.color!;

  bool shown(String key) =>
      find.byKey(Key(key)).evaluate().isNotEmpty;
}

/// WCAG contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

import 'dart:async';

import 'package:cdtp_app/data/robot/robot_scanner.dart';

/// Bluetooth scan for widget tests: [results] are reported, then the scan
/// ends (or stays open with [keepOpen]).
class FakeScanner implements RobotScanner {
  FakeScanner({this.results = const <ScannedRobot>[], this.problem});

  List<ScannedRobot> results;
  String? problem;
  bool keepOpen = false;
  final List<bool> scans = <bool>[];

  @override
  Future<String?> prepare() async => problem;

  @override
  Stream<ScannedRobot> scan({bool onlyRobots = true}) {
    scans.add(onlyRobots);
    final StreamController<ScannedRobot> c = StreamController<ScannedRobot>();
    scheduleMicrotask(() {
      results.forEach(c.add);
      if (!keepOpen) {
        unawaited(c.close());
      }
    });
    return c.stream;
  }

  @override
  Future<void> stop() async {}
}

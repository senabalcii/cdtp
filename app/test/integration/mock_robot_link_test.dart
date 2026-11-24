// End-to-end: the real WebSocket connector against tools/mock_robot.
//
// Runs only when the mock robot URLs are given (CI starts the servers):
//   MOCK_ROBOT_DROPOUT_URL=ws://127.0.0.1:8765/telemetry  (--scenario dropout)
//   MOCK_ROBOT_NORMAL_URL=ws://127.0.0.1:8766/telemetry   (--scenario normal)
import 'dart:async';
import 'dart:io';

import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/domain/link/link_monitor.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final String? dropoutUrl = Platform.environment['MOCK_ROBOT_DROPOUT_URL'];
  final String? normalUrl = Platform.environment['MOCK_ROBOT_NORMAL_URL'];

  test(
    'MD-3: 3 s dropout → Koptu within 2 s, then Bağlı again by itself',
    () async {
      final RobotLinkController link =
          RobotLinkController(store: MemoryAddressStore());
      final Stopwatch sw = Stopwatch()..start();
      final List<(int, LinkStatus)> changes = <(int, LinkStatus)>[];
      final List<int> telemetryAt = <int>[];
      int? lastSeq;
      link.addListener(() {
        if (changes.isEmpty || changes.last.$2 != link.status) {
          changes.add((sw.elapsedMilliseconds, link.status));
        }
        final int? seq = link.lastTelemetry?.seq;
        if (seq != null && seq != lastSeq) {
          lastSeq = seq;
          telemetryAt.add(sw.elapsedMilliseconds);
        }
      });

      expect(link.connect(dropoutUrl!), isTrue);
      // Mock dropout: messages at t=12 and t=13 are skipped (gap 11 → 14 s).
      await Future<void>.delayed(const Duration(seconds: 17));
      link.dispose();

      final int lostAt = changes
          .firstWhere(((int, LinkStatus) c) => c.$2 == LinkStatus.lost,
              orElse: () => fail('never Koptu; changes: $changes'))
          .$1;
      final int lastBefore = telemetryAt.lastWhere((int t) => t < lostAt);
      // "Koptu" appears 2 s after the last message (+ one 100 ms status tick).
      expect(lostAt - lastBefore, inInclusiveRange(2000, 2300),
          reason: 'changes: $changes, telemetry: $telemetryAt');
      // Recovers without user action.
      expect(changes.where(((int, LinkStatus) c) =>
              c.$1 > lostAt && c.$2 == LinkStatus.connected),
          isNotEmpty,
          reason: 'changes: $changes');
      expect(changes.last.$2, LinkStatus.connected, reason: 'changes: $changes');
      // Exactly one dropout, and the two skipped messages are counted.
      expect(link.monitor.dropouts, 1);
      expect(link.monitor.lostCount, 2);
    },
    skip: dropoutUrl == null ? 'MOCK_ROBOT_DROPOUT_URL not set' : false,
    timeout: const Timeout(Duration(seconds: 40)),
  );

  test(
    'MD-3: normal robot → Bağlı at about 1 Hz, hello and clock sync',
    () async {
      final RobotLinkController link =
          RobotLinkController(store: MemoryAddressStore());
      expect(link.connect(normalUrl!), isTrue);
      await Future<void>.delayed(const Duration(seconds: 6));
      try {
        expect(link.status, LinkStatus.connected);
        expect(link.hello?.robotId, 'mock-robot');
        expect(link.hello?.protocol, '0.2');
        expect(link.rateHz, closeTo(1.0, 0.1));
        expect(link.monitor.lostCount, 0);
        expect(link.clockSync.isSynced, isTrue);
        expect(link.clockSync.bestRttMs, lessThan(200));
        expect(link.lastTelemetry?.yawDeg, isNotNull);
      } finally {
        link.dispose();
      }
    },
    skip: normalUrl == null ? 'MOCK_ROBOT_NORMAL_URL not set' : false,
    timeout: const Timeout(Duration(seconds: 30)),
  );
}

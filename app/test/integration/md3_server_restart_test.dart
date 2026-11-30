// MD-3 acceptance (Tester), end to end with the real WebSocket connector:
// the mock robot process is stopped with SIGINT (like Ctrl+C) for 3 s and
// started again. Runs only in CI, where Python and the mock robot are
// installed (MOCK_ROBOT_NORMAL_URL is set there).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/data/robot/robot_connection.dart';
import 'package:cdtp_app/domain/link/link_monitor.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:flutter_test/flutter_test.dart';

const int _port = 8767;

Future<Process> _startMock() async {
  final File script = File('../tools/mock_robot/mock_robot.py');
  if (!script.existsSync()) {
    fail('mock robot not found at ${script.absolute.path}');
  }
  final Process p = await Process.start('python', <String>[
    '-u',
    script.path,
    '--host',
    '127.0.0.1',
    '--port',
    '$_port',
    '--scenario',
    'normal',
  ]);
  final Completer<void> ready = Completer<void>();
  p.stdout.transform(utf8.decoder).listen((String s) {
    if (s.contains('listening') && !ready.isCompleted) {
      ready.complete();
    }
  });
  p.stderr.drain<void>();
  await ready.future.timeout(const Duration(seconds: 10));
  return p;
}

Future<void> _stop(Process p) async {
  p.kill(ProcessSignal.sigint);
  try {
    await p.exitCode.timeout(const Duration(seconds: 2));
  } on TimeoutException {
    p.kill(ProcessSignal.sigkill);
    await p.exitCode;
  }
}

Future<bool> _waitFor(bool Function() done, Duration limit) async {
  final Stopwatch sw = Stopwatch()..start();
  while (!done()) {
    if (sw.elapsed > limit) {
      return false;
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  return true;
}

void main() {
  final bool inCi = Platform.environment['MOCK_ROBOT_NORMAL_URL'] != null;

  test(
    'MD-3: mock robot stopped (Ctrl+C) for 3 s → Koptu, then Bağlı by itself',
    () async {
      Process mock = await _startMock();
      int attempts = 0;
      final RobotLinkController link = RobotLinkController(
        store: MemoryAddressStore(),
        connector: (Uri uri) {
          attempts++;
          return connectWebSocket(uri);
        },
      );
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

      try {
        expect(link.connect('127.0.0.1:$_port/telemetry'), isTrue);
        expect(
            await _waitFor(() => telemetryAt.length >= 3,
                const Duration(seconds: 8)),
            isTrue,
            reason: 'no telemetry; changes: $changes');
        expect(link.status, LinkStatus.connected);

        await _stop(mock);
        final int killedAt = sw.elapsedMilliseconds;
        final int attemptsBefore = attempts;
        await Future<void>.delayed(const Duration(seconds: 3));
        final int attemptsWhileDown = attempts - attemptsBefore;
        expect(link.status, LinkStatus.lost, reason: 'changes: $changes');

        mock = await _startMock();
        final int upAt = sw.elapsedMilliseconds;
        expect(
            await _waitFor(() => link.status == LinkStatus.connected,
                const Duration(seconds: 5)),
            isTrue,
            reason: 'did not recover; changes: $changes');
        final int backAt = sw.elapsedMilliseconds;
        await Future<void>.delayed(const Duration(seconds: 3));

        final int lostAt = changes
            .firstWhere(((int, LinkStatus) c) => c.$2 == LinkStatus.lost,
                orElse: () => fail('never Koptu; changes: $changes'))
            .$1;
        final int lastBefore = telemetryAt.lastWhere((int t) => t < killedAt);
        // ignore: avoid_print
        print('integration/md3_server_restart_test.dart: MD-3: measured: Koptu ${lostAt - lastBefore} ms after last data, '
            'Bağlı ${backAt - upAt} ms after restart, '
            '$attemptsWhileDown attempts in 3 s down');
        expect(lostAt - lastBefore, inInclusiveRange(2001, 2400),
            reason: 'changes: $changes, telemetry: $telemetryAt');
        expect(lostAt, lessThan(upAt), reason: 'Koptu seen before restart');
        expect(backAt - upAt, lessThan(3000));
        // Retries continue but at the configured pace, not in a tight loop.
        expect(attemptsWhileDown, inInclusiveRange(2, 10));
        expect(link.status, LinkStatus.connected);
        expect(link.monitor.dropouts, 1);
        // A restarted robot starts seq again: not counted as lost.
        expect(link.monitor.lostCount, 0);
        expect(link.hello?.robotId, 'mock-robot');
      } finally {
        link.dispose();
        await _stop(mock);
      }
    },
    skip: inCi ? false : 'needs Python mock robot (CI only)',
    timeout: const Timeout(Duration(seconds: 60)),
  );
}

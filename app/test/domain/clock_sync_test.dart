import 'package:cdtp_app/domain/link/clock_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no offset before the first pong', () {
    final ClockSync c = ClockSync();
    expect(c.isSynced, isFalse);
    expect(c.offsetMs, isNull);
    expect(c.robotToAppMs(1000), isNull);
  });

  test('offset = robot − (sent + rtt/2)', () {
    // App clock 10 000 when robot clock is 2 000 (offset −8 000), rtt 40 ms.
    final ClockSync c = ClockSync()
      ..addSample(sentMs: 10000, receivedMs: 10040, robotMs: 2020);
    expect(c.offsetMs, -8000);
    expect(c.bestRttMs, 40);
    // A charging event at robot 8 000 ms happened at app 16 000 ms.
    expect(c.robotToAppMs(8000), 16000);
  });

  test('uses the sample with the smallest round trip', () {
    final ClockSync c = ClockSync()
      ..addSample(sentMs: 0, receivedMs: 400, robotMs: 1000) // rtt 400 → offset 800
      ..addSample(sentMs: 1000, receivedMs: 1010, robotMs: 2005) // rtt 10 → offset 1000
      ..addSample(sentMs: 2000, receivedMs: 2300, robotMs: 3050); // rtt 300 → offset 900
    expect(c.bestRttMs, 10);
    expect(c.offsetMs, 1000);
  });

  test('keeps only the last maxSamples', () {
    final ClockSync c = ClockSync(maxSamples: 2)
      ..addSample(sentMs: 0, receivedMs: 2, robotMs: 101) // rtt 2, offset 100
      ..addSample(sentMs: 10, receivedMs: 30, robotMs: 220) // rtt 20, offset 200
      ..addSample(sentMs: 40, receivedMs: 60, robotMs: 350); // rtt 20, offset 300
    expect(c.offsetMs, 200);
  });

  test('negative round trips are ignored; reset clears', () {
    final ClockSync c = ClockSync()
      ..addSample(sentMs: 100, receivedMs: 50, robotMs: 0);
    expect(c.isSynced, isFalse);
    c.addSample(sentMs: 0, receivedMs: 10, robotMs: 5);
    expect(c.isSynced, isTrue);
    c.reset();
    expect(c.isSynced, isFalse);
  });
}

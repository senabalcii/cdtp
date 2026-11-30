// MD-4 criterion 1: battery %, "Şarj oluyor" and tilt (degrees, one
// decimal) update within 200 ms of every new telemetry.
import 'package:cdtp_app/features/dashboard/live_panel_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'md4_harness.dart';

void main() {
  testWidgets('MD-4 K1: every telemetry is shown within 200 ms',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    final List<(int, double, String)> frames = <(int, double, String)>[
      (82, -1.8, '-1,8°'),
      (81, 0.04, '0,0°'),
      (80, -0.04, '0,0°'),
      (79, 7.26, '7,3°'),
      (100, -29.96, '-30,0°'),
      (0, 3.0, '3,0°'),
    ];
    int seq = 0;
    for (final (int percent, double tilt, String tiltText) in frames) {
      seq++;
      final DateTime sent = h.now;
      h.send(seq: seq, percent: percent, tilt: tilt);
      await h.deliver();
      expect(h.now.difference(sent),
          lessThanOrEqualTo(const Duration(milliseconds: 200)));
      expect(h.value('batteryValue'), '$percent %', reason: 'seq $seq');
      expect(h.value('tiltValue'), tiltText, reason: 'seq $seq');
      expect(h.shown('staleLabel'), isFalse);
      await tester.pump(const Duration(milliseconds: 1000));
    }
    await h.finish();
  });

  testWidgets('MD-4 K1: charging indicator follows true -> false -> true',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    h.send(seq: 1, charging: true);
    await h.deliver();
    expect(h.shown('chargingIndicator'), isTrue);
    expect(find.text('Şarj oluyor'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1000));
    h.send(seq: 2, charging: false);
    await h.deliver();
    expect(h.shown('chargingIndicator'), isFalse);
    expect(find.text('Şarj oluyor'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1000));
    h.send(seq: 3, charging: true);
    await h.deliver();
    expect(h.shown('chargingIndicator'), isTrue);
    await h.finish();
  });

  testWidgets('MD-4 K1: battery outside 0..100 is clamped',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    h.send(seq: 1, percent: 130);
    await h.deliver();
    expect(h.value('batteryValue'), '100 %');
    await tester.pump(const Duration(milliseconds: 1000));
    h.send(seq: 2, percent: -5);
    await h.deliver();
    expect(h.value('batteryValue'), '0 %');
    await h.finish();
  });

  testWidgets('MD-4 K1: values update after the socket drops and reconnects',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    h.send(seq: 1, percent: 82, tilt: -1.8);
    await h.deliver();
    final int before = h.robot.connections.length;

    // Short drop (< 2 s): the app reconnects by itself.
    h.robot.last.drop();
    await h.deliver();
    await tester.pump(const Duration(milliseconds: 600));
    await h.deliver();
    expect(h.robot.connections.length, greaterThan(before));

    h.send(seq: 2, percent: 70, tilt: 3.3, charging: true);
    await h.deliver();
    expect(h.value('batteryValue'), '70 %');
    expect(h.value('tiltValue'), '3,3°');
    expect(h.shown('chargingIndicator'), isTrue);
    expect(h.shown('staleLabel'), isFalse);
    await h.finish();
  });

  testWidgets('MD-4 K1: after a long outage, seq continues and values are live',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    h.send(seq: 1, percent: 82, charging: true);
    await h.deliver();

    h.robot.last.drop();
    await h.deliver();
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await h.deliver();
    expect(h.shown('staleLabel'), isTrue);
    expect(h.shown('chargingIndicator'), isFalse);

    h.send(seq: 5, percent: 64, tilt: -4.44);
    await h.deliver();
    expect(h.shown('staleLabel'), isFalse);
    expect(h.value('batteryValue'), '64 %');
    expect(h.value('tiltValue'), '-4,4°');
    expect(h.link.monitor.lostCount, 3);
    await h.finish();
  });

  test('MD-4 K1: tilt text has exactly one decimal with a comma', () {
    expect(formatTilt(12), '12,0°');
    expect(formatTilt(-1.84), '-1,8°');
    expect(formatTilt(-0.04), '0,0°');
    for (final double d in <double>[-90, -10.1, -1.84, 0, 1.25, 45.678]) {
      expect(RegExp(r'^-?\d+,\d°$').hasMatch(formatTilt(d)), isTrue,
          reason: '$d');
    }
  });
}

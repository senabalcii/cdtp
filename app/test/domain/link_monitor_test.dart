import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/domain/link/link_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime t0 = DateTime(2026, 11, 24, 10);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  test('uses the specification thresholds', () {
    final LinkMonitor m = LinkMonitor();
    expect(m.weakAfter, SpecConfig.linkWeakAfter);
    expect(m.lostAfter, SpecConfig.linkLostAfter);
    expect(m.lostAfter, const Duration(seconds: 2));
  });

  test('connecting until the first telemetry, weak/lost if none comes', () {
    final LinkMonitor m = LinkMonitor()..onConnected(at(0));
    expect(m.statusAt(at(100)), LinkStatus.connecting);
    expect(m.statusAt(at(1500)), LinkStatus.connecting);
    expect(m.statusAt(at(1501)), LinkStatus.weak);
    expect(m.statusAt(at(2001)), LinkStatus.lost);
  });

  test('connected → weak after 1.5 s → lost after 2.0 s (boundaries)', () {
    final LinkMonitor m = LinkMonitor()
      ..onConnected(at(0))
      ..onTelemetry(1, at(0));
    expect(m.statusAt(at(0)), LinkStatus.connected);
    expect(m.statusAt(at(1500)), LinkStatus.connected);
    expect(m.statusAt(at(1501)), LinkStatus.weak);
    expect(m.statusAt(at(2000)), LinkStatus.weak);
    expect(m.statusAt(at(2001)), LinkStatus.lost);
  });

  test('telemetry after silence returns to connected', () {
    final LinkMonitor m = LinkMonitor()
      ..onConnected(at(0))
      ..onTelemetry(1, at(0));
    expect(m.statusAt(at(2500)), LinkStatus.lost);
    m.onTelemetry(2, at(2600));
    expect(m.statusAt(at(2600)), LinkStatus.connected);
  });

  test('a reconnect does not hide the dropout: stays lost until data', () {
    final LinkMonitor m = LinkMonitor()
      ..onConnected(at(0))
      ..onTelemetry(1, at(0));
    m.onConnected(at(3000));
    expect(m.statusAt(at(3100)), LinkStatus.lost);
    expect(m.connectionSilenceAt(at(3100)), const Duration(milliseconds: 100));
    m.onTelemetry(4, at(3200));
    expect(m.statusAt(at(3200)), LinkStatus.connected);
    expect(m.connectionSilenceAt(at(3700)), const Duration(milliseconds: 500));
  });

  test('connection silence is null before any connection', () {
    expect(LinkMonitor().connectionSilenceAt(at(0)), isNull);
  });

  test('lost messages counted from seq gaps, across reconnects', () {
    final LinkMonitor m = LinkMonitor()..onConnected(at(0));
    m.onTelemetry(1, at(0));
    m.onTelemetry(2, at(1000));
    m.onTelemetry(5, at(4000)); // 3, 4 missing
    expect(m.lostCount, 2);
    m.onConnected(at(5000));
    m.onTelemetry(7, at(6000)); // 6 missing
    expect(m.lostCount, 3);
  });

  test('seq going backwards (robot restart) is not counted as loss', () {
    final LinkMonitor m = LinkMonitor()..onConnected(at(0));
    m.onTelemetry(100, at(0));
    m.onTelemetry(1, at(1000));
    m.onTelemetry(2, at(2000));
    expect(m.lostCount, 0);
  });

  test('dropouts are gaps strictly longer than 2.00 s (T11)', () {
    final LinkMonitor m = LinkMonitor()..onConnected(at(0));
    m.onTelemetry(1, at(0));
    m.onTelemetry(2, at(2000)); // exactly 2.00 s: not a dropout
    expect(m.dropouts, 0);
    m.onTelemetry(3, at(4001)); // 2.001 s
    expect(m.dropouts, 1);
    expect(m.longestGap, const Duration(milliseconds: 2001));
  });

  test('rate is about 1 Hz for one message per second', () {
    final LinkMonitor m = LinkMonitor()..onConnected(at(0));
    expect(m.rateHzAt(at(0)), isNull);
    for (int i = 0; i < 6; i++) {
      m.onTelemetry(i + 1, at(i * 1000));
    }
    expect(m.rateHzAt(at(5000)), closeTo(1.0, 1e-9));
  });

  test('rate only uses the last 10 s', () {
    final LinkMonitor m = LinkMonitor()..onConnected(at(0));
    for (int i = 0; i < 10; i++) {
      m.onTelemetry(i + 1, at(i * 100)); // 10 Hz burst
    }
    for (int i = 0; i < 5; i++) {
      m.onTelemetry(20 + i, at(20000 + i * 1000)); // later, 1 Hz
    }
    expect(m.rateHzAt(at(24000)), closeTo(1.0, 1e-9));
  });

  test('malformed frames are counted', () {
    final LinkMonitor m = LinkMonitor()
      ..onMalformed()
      ..onMalformed();
    expect(m.malformedCount, 2);
  });
}

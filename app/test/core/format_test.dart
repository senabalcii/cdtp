import 'package:cdtp_app/core/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatElapsed (mm:ss.d)', () {
    test('zero and sub-tenth values', () {
      expect(formatElapsed(Duration.zero), '00:00.0');
      expect(formatElapsed(const Duration(milliseconds: 99)), '00:00.0');
      expect(formatElapsed(const Duration(milliseconds: 100)), '00:00.1');
    });

    test('truncates, never rounds up', () {
      expect(formatElapsed(const Duration(milliseconds: 1999)), '00:01.9');
      expect(formatElapsed(const Duration(milliseconds: 59999)), '00:59.9');
    });

    test('minutes', () {
      expect(formatElapsed(const Duration(seconds: 60)), '01:00.0');
      expect(formatElapsed(const Duration(minutes: 5, milliseconds: 4321)),
          '05:04.3');
      expect(formatElapsed(const Duration(minutes: 125)), '125:00.0');
    });

    test('negative counts as zero', () {
      expect(formatElapsed(const Duration(seconds: -3)), '00:00.0');
    });
  });

  test('Turkish decimals and units', () {
    expect(formatDecimal(1.04, 1), '1,0');
    expect(formatSeconds(const Duration(seconds: 30)), '30 s');
    expect(formatSeconds(const Duration(seconds: 3), digits: 1), '3,0 s');
    expect(formatSeconds(const Duration(milliseconds: 1500), digits: 1),
        '1,5 s');
    expect(formatMetres(0.8), '0,80 m');
    expect(formatCentimetres(0.2), '20 cm');
    expect(formatCentimetres(0.03), '3 cm');
    expect(formatDegrees(45), '45°');
    expect(formatDegrees(7.5), '7,5°');
  });
}

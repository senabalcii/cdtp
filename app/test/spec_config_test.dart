import 'package:cdtp_app/core/spec_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SpecConfig matches the specification', () {
    test('telemetry is 1 Hz', () {
      expect(SpecConfig.telemetryRateHz, 1.0);
      expect(SpecConfig.telemetryPeriod, const Duration(seconds: 1));
    });

    test('link is lost after 2 s and weak before that', () {
      expect(SpecConfig.linkLostAfter, const Duration(seconds: 2));
      expect(SpecConfig.linkWeakAfter < SpecConfig.linkLostAfter, isTrue);
    });

    test('duration tolerance is ±2 s', () {
      expect(SpecConfig.durationTolerance, const Duration(seconds: 2));
    });

    test('static balance is 30 s and charge start within 5 s', () {
      expect(SpecConfig.staticBalanceDuration, const Duration(seconds: 30));
      expect(SpecConfig.chargeStartWithin, const Duration(seconds: 5));
    });
  });

  group('isDistanceInRange (0.8–1.2 m, inclusive)', () {
    test('accepts the boundaries', () {
      expect(SpecConfig.isDistanceInRange(0.8), isTrue);
      expect(SpecConfig.isDistanceInRange(1.0), isTrue);
      expect(SpecConfig.isDistanceInRange(1.2), isTrue);
    });

    test('rejects values just outside', () {
      expect(SpecConfig.isDistanceInRange(0.79), isFalse);
      expect(SpecConfig.isDistanceInRange(1.21), isFalse);
      expect(SpecConfig.isDistanceInRange(0), isFalse);
    });
  });
}

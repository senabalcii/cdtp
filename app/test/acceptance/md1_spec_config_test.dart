// MD-1 acceptance (Tester): thresholds derived from docs/spec-summary.md,
// written independently of the developer's tests.
import 'package:cdtp_app/core/spec_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Spec 5.2 / Ö4-1 telemetry and link', () {
    test('telemetry rate is 1 Hz and the period is its inverse', () {
      expect(SpecConfig.telemetryRateHz, 1.0);
      expect(
        SpecConfig.telemetryPeriod.inMicroseconds,
        (Duration.microsecondsPerSecond / SpecConfig.telemetryRateHz).round(),
      );
    });

    test('link is lost after exactly 2 s', () {
      expect(SpecConfig.linkLostAfter, const Duration(seconds: 2));
    });

    test('weak warning sits between one telemetry period and the 2 s limit',
        () {
      expect(SpecConfig.linkWeakAfter > SpecConfig.telemetryPeriod, isTrue,
          reason: 'a healthy 1 Hz stream must not be flagged as weak');
      expect(SpecConfig.linkWeakAfter < SpecConfig.linkLostAfter, isTrue,
          reason: 'the user must be warned before the spec limit');
    });
  });

  group('Spec 5.2 evaluation metrics', () {
    test('duration tolerance is ±2 s', () {
      expect(SpecConfig.durationTolerance, const Duration(seconds: 2));
    });

    test('guidance distance window is 0.8–1.2 m', () {
      expect(SpecConfig.minDistanceM, 0.8);
      expect(SpecConfig.maxDistanceM, 1.2);
      expect(SpecConfig.minDistanceM < SpecConfig.maxDistanceM, isTrue);
    });

    test('distance window is inclusive at both ends', () {
      const List<(double, bool)> cases = <(double, bool)>[
        (-1.0, false),
        (0.0, false),
        (0.79, false),
        (0.799, false),
        (0.8, true),
        (0.81, true),
        (1.0, true),
        (1.19, true),
        (1.2, true),
        (1.201, false),
        (1.21, false),
        (5.0, false),
      ];
      for (final (double distance, bool expected) in cases) {
        expect(SpecConfig.isDistanceInRange(distance), expected,
            reason: '$distance m');
      }
    });
  });

  group('Task success metrics', () {
    test('static balance lasts 30 s', () {
      expect(SpecConfig.staticBalanceDuration, const Duration(seconds: 30));
    });

    test('charging start must be detected within 5 s', () {
      expect(SpecConfig.chargeStartWithin, const Duration(seconds: 5));
    });

    test('tilt warning matches the 10° design token', () {
      expect(SpecConfig.tiltWarningDeg, 10.0);
    });
  });
}

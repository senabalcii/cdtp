// MD-4 criterion 4: readable from 1.5 m (large figures, token "metric");
// the card also has to survive large system text on a small phone.
// Real-phone check: docs/test-plans/MD-4-manual.md.
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/features/dashboard/live_status_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md4_harness.dart';

void main() {
  testWidgets('MD-4 K4: battery and tilt use the 36 sp metric size',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    h.send(seq: 1);
    await h.deliver();
    expect(LiveStatusCard.metricFontSize, greaterThanOrEqualTo(36));
    for (final String key in <String>['batteryValue', 'tiltValue']) {
      expect(h.text(key).style!.fontSize, greaterThanOrEqualTo(36),
          reason: key);
    }
    await h.finish();
  });

  const Size smallPhone = Size(320, 568);

  for (final (String name, ThemeData theme) in <(String, ThemeData)>[
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets(
        'MD-4 K4: $name theme, text scale 2.0 on 320x568 - live, weak, lost '
        'states lay out without overflow', (WidgetTester tester) async {
      final Md4Harness h = Md4Harness(tester);
      await h.start(theme: theme, logicalSize: smallPhone, textScale: 2.0);
      expect(tester.takeException(), isNull, reason: 'no data');

      h.send(seq: 1, percent: 100, charging: true, tilt: -12.3);
      await h.deliver();
      expect(h.shown('chargingIndicator'), isTrue);
      expect(h.shown('tiltWarning'), isTrue);
      expect(tester.takeException(), isNull, reason: 'live');

      await tester.pump(const Duration(milliseconds: 1600));
      await h.deliver();
      expect(find.textContaining('Zayıf'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'weak');

      await tester.pump(const Duration(milliseconds: 600));
      await h.deliver();
      expect(h.shown('staleLabel'), isTrue);
      expect(tester.takeException(), isNull, reason: 'lost');
      await h.finish();
    });
  }

  testWidgets('MD-4 K4: card values stay on screen at text scale 2.0',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start(logicalSize: smallPhone, textScale: 2.0);
    h.send(seq: 1, percent: 100, tilt: -29.9);
    await h.deliver();
    for (final String key in <String>['batteryValue', 'tiltValue']) {
      final Rect r = tester.getRect(find.byKey(Key(key)));
      expect(r.left, greaterThanOrEqualTo(0), reason: key);
      expect(r.right, lessThanOrEqualTo(smallPhone.width), reason: key);
    }
    expect(tester.takeException(), isNull);
    await h.finish();
  });
}

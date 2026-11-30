// MD-4 criterion 3: data older than 2 s (SpecConfig.linkLostAfter) is shown
// grey with a "Bağlantı yok" label; a stale "Şarj oluyor" is never shown.
import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/core/theme/app_colors.dart';
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/robot/robot_messages.dart';
import 'package:cdtp_app/features/dashboard/live_panel_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md4_harness.dart';

void main() {
  test('MD-4 K3: threshold is the spec link-lost limit (2 s)', () {
    expect(SpecConfig.linkLostAfter, const Duration(seconds: 2));
    const TelemetryMessage t = TelemetryMessage(
      seq: 1,
      robotTimeMs: 0,
      batteryPercent: 50,
      charging: true,
      tiltDeg: 12,
    );
    final DateTime at = DateTime(2026, 11, 30, 12);
    final LivePanelState s2000 =
        LivePanelState.from(t, at, at.add(const Duration(milliseconds: 2000)));
    final LivePanelState s2001 =
        LivePanelState.from(t, at, at.add(const Duration(milliseconds: 2001)));
    expect(s2000.stale, isFalse);
    expect(s2000.charging, isTrue);
    expect(s2000.tiltWarning, isTrue);
    expect(s2001.stale, isTrue);
    expect(s2001.charging, isFalse);
    expect(s2001.tiltWarning, isFalse);
  });

  /// Sends one frame [offsetMs] after connecting (so it sits at a known
  /// place against the controller's 100 ms status tick).
  Future<Md4Harness> withFrameAt(WidgetTester tester, int offsetMs,
      {ThemeData? theme}) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start(theme: theme);
    await tester.pump(Duration(milliseconds: offsetMs));
    h.send(seq: 1, charging: true, tilt: 12);
    await h.deliver();
    expect(h.shown('staleLabel'), isFalse);
    expect(h.shown('chargingIndicator'), isTrue);
    return h;
  }

  testWidgets('MD-4 K3: on the screen, 2000 ms is live, 2001 ms is stale',
      (WidgetTester tester) async {
    // Frame at 99 ms: the status tick at 2100 ms is 2001 ms after it.
    final Md4Harness h = await withFrameAt(tester, 99);
    await tester.pump(const Duration(milliseconds: 2000));
    await h.deliver();
    expect(h.shown('staleLabel'), isFalse, reason: 'exactly 2000 ms');
    expect(h.shown('chargingIndicator'), isTrue);

    await tester.pump(const Duration(milliseconds: 1));
    await h.deliver();
    expect(h.shown('staleLabel'), isTrue, reason: '2001 ms');
    expect(find.text('Koptu'), findsOneWidget, reason: 'same moment as Koptu');
    await h.finish();
  });

  testWidgets('MD-4 K3: frame on a tick: live at +2000 ms, stale by +2100 ms',
      (WidgetTester tester) async {
    final Md4Harness h = await withFrameAt(tester, 100);
    await tester.pump(const Duration(milliseconds: 2000));
    await h.deliver();
    expect(h.shown('staleLabel'), isFalse, reason: 'exactly 2000 ms');
    await tester.pump(const Duration(milliseconds: 100));
    await h.deliver();
    expect(h.shown('staleLabel'), isTrue);
    await h.finish();
  });

  testWidgets('MD-4 K3: stale = grey values + icon + text, no charging/warning',
      (WidgetTester tester) async {
    final Md4Harness h = await withFrameAt(tester, 0);
    final StatusColors status = AppTheme.light.extension<StatusColors>()!;
    expect(h.shown('tiltWarning'), isTrue);
    await tester.pump(const Duration(milliseconds: 2200));
    await h.deliver();

    expect(h.shown('staleLabel'), isTrue);
    expect(h.value('staleLabel'), contains('Bağlantı yok'));
    expect(find.byIcon(Icons.portable_wifi_off), findsWidgets);
    expect(h.value('batteryValue'), '82 %', reason: 'last known value');
    expect(h.color('batteryValue'), status.muted);
    expect(h.color('tiltValue'), status.muted);
    expect(h.shown('chargingIndicator'), isFalse);
    expect(find.text('Şarj oluyor'), findsNothing);
    expect(h.shown('tiltWarning'), isFalse);
    await h.finish();
  });

  testWidgets('MD-4 K3: stale charging stays hidden for a long outage',
      (WidgetTester tester) async {
    final Md4Harness h = await withFrameAt(tester, 0);
    for (int i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (i >= 21) {
        expect(h.shown('chargingIndicator'), isFalse, reason: 'tick $i');
      }
    }
    await h.finish();
  });

  testWidgets('MD-4 K3: before any data the card is stale with dashes',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    expect(h.value('batteryValue'), '—');
    expect(h.value('tiltValue'), '—');
    expect(h.shown('chargingIndicator'), isFalse);
    expect(h.shown('staleLabel'), isTrue);
    await h.finish();
  });

  for (final (String name, ThemeData theme, AppColors tokens) in <(
    String,
    ThemeData,
    AppColors
  )>[
    ('light', AppTheme.light, AppColors.light),
    ('dark', AppTheme.dark, AppColors.dark),
  ]) {
    testWidgets('MD-4 K3: $name theme, stale values meet 4.5:1 on the card',
        (WidgetTester tester) async {
      final Md4Harness h = await withFrameAt(tester, 0, theme: theme);
      final Color card = theme.colorScheme.surfaceContainerHighest;
      expect(card, tokens.surfaceAlt);
      expect(contrast(h.color('tiltValue'), card), greaterThanOrEqualTo(4.5),
          reason: 'warning colour');
      await tester.pump(const Duration(milliseconds: 2200));
      await h.deliver();
      expect(h.shown('staleLabel'), isTrue);
      for (final String key in <String>[
        'batteryValue',
        'tiltValue',
        'staleLabel'
      ]) {
        expect(h.color(key), tokens.muted, reason: key);
        expect(contrast(h.color(key), card), greaterThanOrEqualTo(4.5),
            reason: key);
      }
      // Fresh values are visibly different from stale ones.
      expect(tokens.onSurface, isNot(tokens.muted));
      await h.finish();
    });
  }
}

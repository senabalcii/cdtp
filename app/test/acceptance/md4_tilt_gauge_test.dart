// MD-4 criterion 2: the tilt is also shown on a visual gauge; |tilt| above
// SpecConfig.tiltWarningDeg is highlighted (s2-dashboard.md item 2).
import 'dart:ui' as ui;

import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/core/theme/app_colors.dart';
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md4_harness.dart';

/// Records the lines a painter draws.
class _LineCanvas implements ui.Canvas {
  final List<(Offset, Offset)> lines = <(Offset, Offset)>[];

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => lines.add((p1, p2));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  /// Lines drawn by the gauge painter at its current size.
  List<(Offset, Offset)> gaugeLines(WidgetTester tester) {
    final Finder paint = find.descendant(
      of: find.byKey(const Key('tiltGauge')),
      matching: find.byType(CustomPaint),
    );
    final CustomPaint widget = tester.widget<CustomPaint>(paint.first);
    final _LineCanvas canvas = _LineCanvas();
    widget.painter!.paint(canvas, tester.getSize(paint.first));
    return canvas.lines;
  }

  testWidgets('MD-4 K2: gauge is visible and has a needle with data',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    expect(find.byKey(const Key('tiltGauge')), findsOneWidget);
    expect(gaugeLines(tester), isEmpty, reason: 'no data, no needle');
    h.send(seq: 1, tilt: 0);
    await h.deliver();
    final List<(Offset, Offset)> lines = gaugeLines(tester);
    expect(lines, hasLength(1));
    final (Offset base, Offset tip) = lines.single;
    expect(tip.dx, closeTo(base.dx, 0.01), reason: '0° points straight up');
    expect(tip.dy, lessThan(base.dy));
    await h.finish();
  });

  testWidgets('MD-4 K2: needle moves with the tilt direction',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    h.send(seq: 1, tilt: 15);
    await h.deliver();
    final (Offset b1, Offset right) = gaugeLines(tester).single;
    expect(right.dx, greaterThan(b1.dx));
    await tester.pump(const Duration(seconds: 1));
    h.send(seq: 2, tilt: -15);
    await h.deliver();
    final (Offset b2, Offset left) = gaugeLines(tester).single;
    expect(left.dx, lessThan(b2.dx));
    await h.finish();
  });

  testWidgets('MD-4 K2: extreme tilt ±90° clamps the needle to the gauge end',
      (WidgetTester tester) async {
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    final Map<double, (Offset, Offset)> needle = <double, (Offset, Offset)>{};
    int seq = 0;
    for (final double tilt in <double>[30, 90, -30, -90]) {
      seq++;
      h.send(seq: seq, tilt: tilt);
      await h.deliver();
      expect(tester.takeException(), isNull);
      needle[tilt] = gaugeLines(tester).single;
      await tester.pump(const Duration(seconds: 1));
    }
    expect(needle[90], needle[30]);
    expect(needle[-90], needle[-30]);
    final (Offset base, Offset tip) = needle[90]!;
    expect(tip.dy, closeTo(base.dy, 0.01), reason: 'horizontal at the end');
    // The number itself is not clamped.
    expect(h.value('tiltValue'), '-90,0°');
    await h.finish();
  });

  testWidgets('MD-4 K2: warning boundary at exactly ±10.0 vs ±10.1',
      (WidgetTester tester) async {
    expect(SpecConfig.tiltWarningDeg, 10.0);
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    final StatusColors status = AppTheme.light.extension<StatusColors>()!;
    int seq = 0;
    for (final (double tilt, bool warn) in <(double, bool)>[
      (10.0, false),
      (-10.0, false),
      (10.1, true),
      (-10.1, true),
      (9.9, false),
    ]) {
      seq++;
      h.send(seq: seq, tilt: tilt);
      await h.deliver();
      expect(h.shown('tiltWarning'), warn, reason: '$tilt');
      expect(h.color('tiltValue') == status.warning, warn, reason: '$tilt');
      if (warn) {
        // Never colour alone: icon and text too.
        expect(
            find.descendant(
                of: find.byKey(const Key('tiltWarning')),
                matching: find.byIcon(Icons.warning_amber)),
            findsOneWidget);
        expect(find.text('10° üzeri'), findsOneWidget);
      }
      await tester.pump(const Duration(seconds: 1));
    }
    await h.finish();
  });

  testWidgets('MD-4 K2: gauge has a spoken label with the value',
      (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final Md4Harness h = Md4Harness(tester);
    await h.start();
    expect(find.bySemanticsLabel('Eğim göstergesi, veri yok'), findsOneWidget);
    h.send(seq: 1, tilt: -10.1);
    await h.deliver();
    expect(find.bySemanticsLabel('Eğim göstergesi, -10,1 derece'),
        findsOneWidget);
    await h.finish();
    semantics.dispose();
  });
}

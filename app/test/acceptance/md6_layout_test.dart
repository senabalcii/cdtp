// MD-6 layout and accessibility: camera notice card on S2, recording error
// banner on S4 and the low-storage reason under "Testi Başlat", with system
// text x2.0 on a 320x568 dp phone (light / dark), real Roboto.
import 'package:cdtp_app/core/camera_config.dart';
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md4_harness.dart' show loadRoboto;
import 'md6_harness.dart';

const Size _small = Size(320, 568);

void main() {
  setUpAll(() async {
    await loadRoboto();
  });

  void onScreen(WidgetTester tester, Finder f, String what) {
    final Rect r = tester.getRect(f);
    expect(r.left, greaterThanOrEqualTo(-0.5), reason: what);
    expect(r.right, lessThanOrEqualTo(_small.width + 0.5), reason: what);
    expect(r.top, greaterThanOrEqualTo(-0.5), reason: what);
    expect(r.bottom, lessThanOrEqualTo(_small.height + 0.5), reason: what);
  }

  Future<void> sweep(WidgetTester tester) async {
    final Finder list = find.byType(Scrollable).first;
    final ScrollableState st = tester.state<ScrollableState>(list);
    int guard = 0;
    expect(tester.takeException(), isNull, reason: 'top');
    while (st.position.pixels < st.position.maxScrollExtent && guard < 60) {
      await tester.drag(list, const Offset(0, -120));
      await tester.pump();
      expect(tester.takeException(), isNull,
          reason: 'at ${st.position.pixels}');
      guard++;
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull, reason: 'end');
  }

  for (final (String name, ThemeData theme) in <(String, ThemeData)>[
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    for (final CameraStatus status in <CameraStatus>[
      CameraStatus.denied,
      CameraStatus.failed,
    ]) {
      testWidgets('S2 camera card ${status.name}, $name, text x2.0 on 320x568',
          (WidgetTester tester) async {
        final Md6Harness h = Md6Harness(tester);
        await h.start(
            openResult: status,
            theme: theme,
            logicalSize: _small,
            textScale: 2.0);
        expect(tester.takeException(), isNull);
        final Finder card = find.byKey(const Key('cameraNotice'));
        // Below the fold at x2.0: the lazy ListView builds it on scroll.
        await tester.scrollUntilVisible(card, 80,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(tester.takeException(), isNull);
        final Finder action = find.byKey(const Key('cameraNoticeAction'));
        await tester.ensureVisible(action);
        await tester.pump();
        onScreen(tester, action, 'card button');
        final Size btn = tester.getSize(action);
        expect(btn.height, greaterThanOrEqualTo(48));
        expect(btn.width, greaterThanOrEqualTo(48));
        expect(tester.getRect(find.byKey(const Key('cameraNoticeText'))).right,
            lessThanOrEqualTo(_small.width));
        await sweep(tester);
        onScreen(tester, find.byKey(const Key('startButton')), 'start');
        await h.finish();
      });
    }

    testWidgets('S2 low storage reason, $name, text x2.0 on 320x568',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(
          free: CameraConfig.minFreeBytes - 1,
          theme: theme,
          logicalSize: _small,
          textScale: 2.0);
      expect(tester.takeException(), isNull);
      expect(h.reason, startsWith('Depolama yetersiz'));
      onScreen(tester, find.byKey(const Key('startBlockReason')), 'reason');
      onScreen(tester, find.byKey(const Key('startButton')), 'start');
      await sweep(tester);
      await h.finish();
    });
  }

  testWidgets('S4 recording error banner, text x2.0 on 320x568',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start(failStart: true, logicalSize: _small, textScale: 2.0);
    await h.pressStart();
    expect(tester.takeException(), isNull);
    final Finder banner = find.byKey(const Key('recordingErrorBanner'));
    expect(banner, findsOneWidget);
    onScreen(tester, banner, 'banner');
    await sweep(tester);
    onScreen(tester, find.byKey(const Key('finishButton')), 'finish');
    await h.holdFinish();
    await h.finish();
  });

  testWidgets('S2 camera card: tap targets and labels',
      (WidgetTester tester) async {
    final SemanticsHandle sem = tester.ensureSemantics();
    final Md6Harness h = Md6Harness(tester);
    await h.start(openResult: CameraStatus.denied);
    await tester.ensureVisible(find.byKey(const Key('cameraNotice')));
    await tester.pump();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(find.bySemanticsLabel('Ayarları aç'), findsOneWidget);
    await h.finish();
    sem.dispose();
  });

  testWidgets('S4 recording error banner is announced (live region)',
      (WidgetTester tester) async {
    final SemanticsHandle sem = tester.ensureSemantics();
    final Md6Harness h = Md6Harness(tester);
    await h.start(failStart: true);
    await h.pressStart();
    final Semantics wrapper = tester.widget<Semantics>(find
        .ancestor(
            of: find.byKey(const Key('recordingErrorBanner')),
            matching: find.byType(Semantics))
        .first);
    expect(wrapper.properties.liveRegion, isTrue);
    await h.holdFinish();
    await h.finish();
    sem.dispose();
  });
}

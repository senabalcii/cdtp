// MD-8 acceptance: per-frame analysis time on 1280×720 (input for the
// phone measurement in docs/test-plans/MD-8-manual.md). CI runs the Dart
// VM (JIT, x86); a phone runs AOT on ARM, usually 1–3× slower per core.
// The bound here is loose on purpose: it only catches a large regression.
import 'package:cdtp_app/domain/vision/aruco_detector.dart';
import 'package:cdtp_app/domain/vision/frame_analyzer.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show debugPrint;

import 'md8_harness.dart';
import '../support/marker_sizes.dart';

double _msPerFrame(void Function(GrayImage) f, List<GrayImage> frames,
    {int rounds = 3}) {
  for (final GrayImage g in frames) {
    f(g); // warm-up (JIT)
  }
  final Stopwatch sw = Stopwatch()..start();
  int n = 0;
  for (int r = 0; r < rounds; r++) {
    for (final GrayImage g in frames) {
      f(g);
      n++;
    }
  }
  return sw.elapsedMicroseconds / 1000 / n;
}

void main() {
  test('analysis time per 1280×720 frame (full frame and search window)',
      () {
    for (final String name in <String>['clutter', 'rb_multi', 'acc_side_25_0']) {
      final Md8Fixture f = Md8Fixture.load(name);
      final List<GrayImage> frames = <GrayImage>[
        for (int s = 0; s < 3; s++) f.noisy(s, sigma: 3),
      ];
      final double full =
          _msPerFrame((GrayImage g) => const ArucoDetector().detect(g), frames);
      final FrameAnalyzer an = FrameAnalyzer(intrinsics: f.intrinsics, sizes: tenCmSizes);
      final double tracked =
          _msPerFrame((GrayImage g) => an.analyze(g), frames);
      debugPrint('MD8|perf|$name|full frame ${full.toStringAsFixed(1)} ms'
          '|FrameAnalyzer ${tracked.toStringAsFixed(1)} ms'
          '|window ${an.window}');
      expect(full, lessThan(1500));
    }
  });
}

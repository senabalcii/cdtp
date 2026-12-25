// MD-8 acceptance, criterion 2: a 1,0 m move is measured within ±5 cm.
// Independent OpenCV frames (gen_md8.py): camera 0,8 m high, pitched 10°
// down, 1280×720, 65°; robot marker 10 cm at 0,35 m. Each case: the start
// frame for 0,6 s, then the end frame for 0,6 s at 15 fps through the full
// pipeline (FrameAnalyzer → MotionTracker, T0 filter), with fresh sensor
// noise on every frame. The intrinsics are exact here; the default 65°
// field of view on a real phone is a separate risk (MD-7, manual plan).
import 'dart:math' as math;

import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/domain/vision/frame_analyzer.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show debugPrint;

import 'md8_harness.dart';
import '../support/marker_sizes.dart';

MarkerFace _face(String s) => switch (s) {
      'front' => MarkerFace.front,
      'back' => MarkerFace.back,
      'left' => MarkerFace.left,
      _ => MarkerFace.right,
    };

/// Runs start and end frames through the pipeline; returns the tracker.
MotionTracker runMove(String name, {int framesEach = 9, int seed = 0}) {
  final Md8Fixture a = Md8Fixture.load('${name}_0');
  final Md8Fixture b = Md8Fixture.load('${name}_1');
  final FrameAnalyzer analyzer = FrameAnalyzer(intrinsics: a.intrinsics, sizes: tenCmSizes);
  final MotionTracker tracker = MotionTracker(face: _face(a.face));
  int i = 0;
  for (final Md8Fixture f in <Md8Fixture>[a, b]) {
    for (int k = 0; k < framesEach; k++, i++) {
      tracker.add(Duration(milliseconds: i * 66),
          analyzer.analyze(f.noisy(seed * 1000 + i)));
    }
  }
  return tracker;
}

void main() {
  for (final String name in <String>[
    'acc_side_20',
    'acc_side_25',
    'acc_side_30',
    'acc_toward',
    'acc_away',
    'acc_diag30',
    'acc_oblique40',
    'acc_left_face',
    'acc_pitch4',
  ]) {
    test('$name: 1,0 m move measured within ±5 cm, direction forward', () {
      final Point2 truth = Md8Fixture.load('${name}_1').floorEnd;
      for (final int seed in <int>[0, 1]) {
        final MotionTracker t = runMove(name, seed: seed);
        expect(t.samples.every((TrackSample s) => s.robotVisible), isTrue,
            reason: 'marker seen in every frame');
        final TrackSample last = t.samples.last;
        final double dist = math.sqrt(last.position!.x * last.position!.x +
            last.position!.y * last.position!.y);
        final double ex = last.position!.x - truth.x;
        final double ey = last.position!.y - truth.y;
        debugPrint('MD8|acc|$name|seed $seed|distance '
            '${dist.toStringAsFixed(4)} m|err '
            '${((dist - 1.0) * 100).toStringAsFixed(2)} cm|pos err '
            '(${(ex * 100).toStringAsFixed(2)}, ${(ey * 100).toStringAsFixed(2)}) cm'
            '|heading ${last.headingDeg?.toStringAsFixed(1)}°');
        // T3: straight-line distance on the floor.
        expect((dist - 1.0).abs(), lessThanOrEqualTo(0.05), reason: name);
        // T4: displacement along the start forward axis is positive.
        expect(last.position!.x, greaterThan(0.9), reason: name);
        // Same heading at start and end (pure translation).
        expect(last.headingDeg!.abs(), lessThan(10), reason: name);
        // T2 fired once, at the first end frame.
        final List<TrackEvent> moves = t.events
            .where((TrackEvent e) => e.kind == TrackEventKind.moveStarted)
            .toList();
        expect(moves, hasLength(1));
        expect(moves.single.value, greaterThanOrEqualTo(SpecConfig.moveStartM));
      }
    });
  }

  test('heading: a 30° left turn reads +30° (± 3°)', () {
    // Two fixtures with known headings 0° and 30° (left turn; positions
    // differ, only the heading is checked).
    final Md8Fixture a = Md8Fixture.load('acc_side_25_0'); // heading 0°
    final Md8Fixture b = Md8Fixture.load('acc_diag30_0'); // heading 30°
    final FrameAnalyzer an = FrameAnalyzer(intrinsics: a.intrinsics, sizes: tenCmSizes);
    final MotionTracker t = MotionTracker(face: MarkerFace.right);
    for (int i = 0; i < 6; i++) {
      t.add(Duration(milliseconds: i * 66), an.analyze(a.noisy(i)));
    }
    for (int i = 6; i < 12; i++) {
      t.add(Duration(milliseconds: i * 66), an.analyze(b.noisy(i)));
    }
    final double h = t.samples.last.headingDeg!;
    debugPrint('MD8|heading|0→30° turn|${h.toStringAsFixed(2)}°');
    expect(h, closeTo(30, 3));
  });
}

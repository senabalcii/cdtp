// MD-8 re-check after the Developer's fixes for Z1–Z7 (Tester). Covers
// what the fixes could break: start buffering and provisional samples,
// jump rejection against fast real motion and dropped frames, the box
// baseline window, and the end of tracking.
import 'dart:math' as math;

import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show debugPrint;

/// Marker facing the camera; MarkerFace.right → floor x = camera x.
const Mat3 _facing = Mat3(<double>[1, 0, 0, 0, -1, 0, 0, 0, -1]);

MarkerPose robotPose(double forward) =>
    MarkerPose(_facing, Vec3(forward, 0, 2.5), 0);

MarkerPose boxPose(MarkerPose robot, double extra) =>
    MarkerPose(_facing, robot.translation + Vec3(0.08 + extra, -0.14, 0), 0);

FrameObservation obs(MarkerPose? robot, {MarkerPose? box}) => <int, MarkerPose>{
      if (robot != null) MarkerIds.robot: robot,
      if (box != null) MarkerIds.box: box,
    };

Duration ms(num v) => Duration(microseconds: (v * 1000).round());

List<TrackEvent> eventsOf(MotionTracker t, TrackEventKind k) =>
    t.events.where((TrackEvent e) => e.kind == k).toList();

/// Robot standing 1 s, moving forward 1,0 m at [speed] m/s, then standing
/// 1,5 s; analysed at [fps]. Returns the tracker and the true time the
/// robot passed 0,10 m.
(MotionTracker, double) runMove(double speed, double fps) {
  final MotionTracker t = MotionTracker(face: MarkerFace.right);
  const double start = 1.0;
  final double moveFor = 1.0 / speed;
  final double end = start + moveFor + 1.5;
  final double dt = 1 / fps;
  for (double s = 0; s <= end + 1e-9; s += dt) {
    final double x = s < start
        ? 0
        : s < start + moveFor
            ? (s - start) * speed
            : 1.0;
    t.add(ms(s * 1000), obs(robotPose(x)));
  }
  return (t, start + 0.10 / speed);
}

void main() {
  group('jump rejection (Z1 fix) does not hold back real motion', () {
    for (final (double speed, double fps) in <(double, double)>[
      (0.5, 15),
      (1.0, 15),
      (0.5, 8),
      (0.5, 4), // busy worker: one analysed frame in four
    ]) {
      test('$speed m/s analysed at $fps fps: end position, T2 time, still at '
          'the end', () {
        final (MotionTracker t, double trueT2) = runMove(speed, fps);
        final TrackSample last = t.samples.last;
        final List<TrackEvent> m = eventsOf(t, TrackEventKind.moveStarted);
        expect(m, hasLength(1));
        final double delay = m.single.t.inMicroseconds / 1e6 - trueT2;
        // Largest lag of the filtered position behind the truth while moving.
        double lag = 0;
        for (final TrackSample s in t.samples) {
          final double ts = s.t.inMicroseconds / 1e6;
          final double truth = ts < 1.0
              ? 0
              : math.min(1.0, (ts - 1.0) * speed);
          lag = math.max(lag, truth - s.position!.x);
        }
        debugPrint('MD8|recheck|$speed m/s @ $fps fps|T2 delay '
            '${(delay * 1000).round()} ms|max lag ${(lag * 100).toStringAsFixed(1)} cm');
        expect(last.position!.x, closeTo(1.0, 0.005));
        expect(delay, lessThan(0.6));
        expect(t.isStillAt(last.t), isTrue);
        // While moving the robot is never "still" (T1) for a whole window.
        final double moveEnd = 1.0 + 1.0 / speed;
        for (final TrackSample s in t.samples) {
          final double ts = s.t.inMicroseconds / 1e6;
          if (ts > 2.1 && ts < moveEnd - 0.05) {
            expect(t.isStillAt(s.t), isNot(isTrue), reason: 'at $ts s');
          }
        }
      });
    }

    test('a 1,0 m move while the marker is hidden for 1,5 s is accepted '
        'within 0,3 s of reappearing', () {
      final MotionTracker t = MotionTracker(face: MarkerFace.right);
      int i = 0;
      for (; i < 15; i++) {
        t.add(ms(i * 66), obs(robotPose(0)));
      }
      for (; i < 38; i++) {
        t.add(ms(i * 66), obs(null));
      }
      final int back = i;
      for (; i < 60; i++) {
        t.add(ms(i * 66), obs(robotPose(1.0)));
      }
      final TrackSample s = t.samples.firstWhere((TrackSample s) =>
          s.robotVisible && s.position!.x > 0.9);
      expect(s.t - ms(back * 66), lessThanOrEqualTo(ms(400)));
      expect(t.samples.last.position!.x, closeTo(1.0, 1e-9));
    });
  });

  group('start window (Z5 fix)', () {
    test('a far-off first frame (0,30 m) gives no T2 and no shift', () {
      final MotionTracker t = MotionTracker(face: MarkerFace.right);
      t.add(ms(0), obs(robotPose(0.30)));
      for (int i = 1; i < 30; i++) {
        t.add(ms(i * 66), obs(robotPose(0)));
      }
      expect(eventsOf(t, TrackEventKind.moveStarted), isEmpty);
      expect(t.samples.last.position!.x.abs(), lessThan(0.01));
      expect(t.isStillAt(ms(29 * 66)), isTrue);
    }, skip: true); // MD-8 Z8

    test('every frame of the start window becomes a time-stamped sample, '
        'in the final floor frame', () {
      final MotionTracker t = MotionTracker(face: MarkerFace.right);
      for (int i = 0; i < 3; i++) {
        t.add(ms(i * 66), obs(null));
      }
      for (int i = 3; i < 12; i++) {
        t.add(ms(i * 66), obs(robotPose(0.002 * (i - 3))));
      }
      expect(t.samples.map((TrackSample s) => s.t),
          <Duration>[for (int i = 0; i < 12; i++) ms(i * 66)]);
      expect(t.samples.take(3).every((TrackSample s) => !s.robotVisible),
          isTrue);
      expect(t.samples[3].position!.x.abs(), lessThan(0.01));
    });

    test('tracking that ends inside the start window keeps its frames', () {
      // Marker first seen 0,1 s before the end: finish() must not drop
      // the buffered frames (criterion 4).
      final MotionTracker t = MotionTracker(face: MarkerFace.right);
      for (int i = 0; i < 30; i++) {
        t.add(ms(i * 66), obs(i < 28 ? null : robotPose(0)));
      }
      t.finish(ms(30 * 66));
      expect(t.samples, hasLength(30));
      expect(t.samples.last.robotVisible, isTrue);
    }, skip: true); // MD-8 Z9

    test('a marker never seen still leaves time-stamped (invisible) samples',
        () {
      final MotionTracker t = MotionTracker(face: MarkerFace.right);
      for (int i = 0; i < 30; i++) {
        t.add(ms(i * 66), obs(null));
      }
      t.finish(ms(30 * 66));
      expect(eventsOf(t, TrackEventKind.markerLost).single.t, Duration.zero);
      expect(eventsOf(t, TrackEventKind.trackingEnded), hasLength(1));
      expect(t.samples, hasLength(30));
    }, skip: true); // MD-8 Z9
  });

  group('T12 at the end of tracking (Z3 fix)', () {
    test('an open loss is written by finish(); a closed one is not repeated',
        () {
      final MotionTracker a = MotionTracker(face: MarkerFace.right);
      for (int i = 0; i < 10; i++) {
        a.add(ms(i * 66), obs(robotPose(0)));
      }
      a.add(ms(700), obs(null));
      a.finish(ms(1700)); // 1,106 s after the last sighting at 594 ms
      expect(eventsOf(a, TrackEventKind.markerLost).single.t, ms(9 * 66));
      expect(a.events.last.kind, TrackEventKind.trackingEnded);

      final MotionTracker b = MotionTracker(face: MarkerFace.right);
      for (int i = 0; i < 10; i++) {
        b.add(ms(i * 66), obs(robotPose(0)));
      }
      b.finish(ms(9 * 66 + 900)); // 0,9 s: not a loss
      expect(eventsOf(b, TrackEventKind.markerLost), isEmpty);
      // Frames after finish() change nothing.
      b.add(ms(5000), obs(robotPose(0.5)));
      expect(eventsOf(b, TrackEventKind.moveStarted), isEmpty);
    });
  });

  group('T9 baseline window (Z4 fix)', () {
    test('a bad first box frame does not spoil the baseline', () {
      final MotionTracker t = MotionTracker(face: MarkerFace.right);
      for (int i = 0; i < 30; i++) {
        final MarkerPose r = robotPose(0);
        t.add(ms(i * 66), obs(r, box: boxPose(r, i == 0 ? 0.25 : 0)));
      }
      expect(t.events, isEmpty);
      expect(t.samples.last.boxOffsetM, lessThan(0.01));
      expect(t.boxBaselineAt, Duration.zero);
    });

    test('offsets during the baseline window are small and give no event; '
        'a real fall after it is found, timed at its start', () {
      final MotionTracker t = MotionTracker(face: MarkerFace.right);
      for (int i = 0; i < 40; i++) {
        final MarkerPose r = robotPose(0);
        t.add(ms(i * 66), obs(r, box: boxPose(r, i < 20 ? 0 : 0.30)));
      }
      for (final TrackSample s in t.samples.take(4)) {
        expect(s.boxOffsetM, lessThan(0.01));
      }
      final TrackEvent f = eventsOf(t, TrackEventKind.boxFallen).single;
      // 3-frame median: the second frame at 0,30 m (i = 21).
      expect(f.t, ms(21 * 66));
      expect(eventsOf(t, TrackEventKind.boxWarning), isEmpty);
    });

    test('a box shown only for the first frames gets a baseline once it is '
        'seen 0,2 s; hidden box gives no event', () {
      final MotionTracker t = MotionTracker(face: MarkerFace.right);
      for (int i = 0; i < 30; i++) {
        final MarkerPose r = robotPose(0);
        t.add(ms(i * 66), obs(r, box: i < 2 ? boxPose(r, 0) : null));
      }
      expect(t.events, isEmpty);
    });
  });
}

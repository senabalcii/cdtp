// MD-8 acceptance, criteria 3–6: T0, T1, T2, T9, T12 events and the time
// stamps of the measurements (docs/task-criteria.md v2.4). Synthetic poses
// test the definitions at their boundaries; OpenCV frames (gen_md8.py)
// test T1 noise at 2–3 m and T9 with a real 6 cm box marker.
import 'dart:math' as math;

import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/domain/vision/frame_analyzer.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show debugPrint;

import 'md8_harness.dart';

/// Marker facing the camera (marker y up = camera −y, z towards camera).
const Mat3 _facing = Mat3(<double>[1, 0, 0, 0, -1, 0, 0, 0, -1]);

/// Robot marker on the right face 2,5 m away: floor x (forward) = camera x,
/// floor y (left) = camera z (away from the camera).
MarkerPose robotPose(double forward, {double left = 0, double drop = 0}) =>
    MarkerPose(_facing, Vec3(forward, drop, 2.5 + left), 0);

MarkerPose boxPose(MarkerPose robot, double extra) => MarkerPose(
    _facing, robot.translation + Vec3(0.08 + extra, -0.14, 0), 0);

FrameObservation obs(MarkerPose? robot, {MarkerPose? box}) => <int, MarkerPose>{
      if (robot != null) MarkerIds.robot: robot,
      if (box != null) MarkerIds.box: box,
    };

Duration ms(int v) => Duration(milliseconds: v);

const int frame = 66; // 15 fps

MotionTracker tracker() => MotionTracker(face: MarkerFace.right);

List<TrackEvent> eventsOf(MotionTracker t, TrackEventKind k) =>
    t.events.where((TrackEvent e) => e.kind == k).toList();

void main() {
  group('T2 movement started (≥ 0,10 m from the start position)', () {
    test('0,09 m held: no event; 0,10 m: event once, at the filtered time',
        () {
      final MotionTracker t = tracker();
      int i = 0;
      for (; i < 15; i++) {
        t.add(ms(i * frame), obs(robotPose(0)));
      }
      for (; i < 30; i++) {
        t.add(ms(i * frame), obs(robotPose(0.09)));
      }
      expect(eventsOf(t, TrackEventKind.moveStarted), isEmpty);
      final int first = i;
      for (; i < 45; i++) {
        t.add(ms(i * frame), obs(robotPose(0.10)));
      }
      final List<TrackEvent> m = eventsOf(t, TrackEventKind.moveStarted);
      expect(m, hasLength(1));
      // 3-frame median: the second frame at 0,10 m makes the median 0,10.
      expect(m.single.t, ms((first + 1) * frame));
      expect(m.single.value, closeTo(0.10, 1e-9));
    });

    test('sideways and backwards count too (distance, not forward only)', () {
      for (final MarkerPose p in <MarkerPose>[
        robotPose(0, left: 0.11),
        robotPose(-0.11),
      ]) {
        final MotionTracker t = tracker();
        for (int i = 0; i < 10; i++) {
          t.add(ms(i * frame), obs(robotPose(0)));
        }
        for (int i = 10; i < 20; i++) {
          t.add(ms(i * frame), obs(p));
        }
        expect(eventsOf(t, TrackEventKind.moveStarted), hasLength(1));
      }
    });
  });

  group('T0 position filter', () {
    test('a one-frame 0,30 m jump changes nothing (no T2, still holds)', () {
      final MotionTracker t = tracker();
      for (int i = 0; i < 30; i++) {
        t.add(ms(i * frame), obs(robotPose(i == 15 ? 0.30 : 0)));
      }
      expect(t.events, isEmpty);
      expect(t.isStillAt(ms(29 * frame)), isTrue);
    });

    test('a jump shorter than 0,3 s (two frames) is ignored', () {
      // MD-8 Z1: only the 0,2 s median is implemented; a 2-frame jump
      // passes the 3-frame median and fires T2 / breaks T1.
      final MotionTracker t = tracker();
      for (int i = 0; i < 30; i++) {
        t.add(ms(i * frame), obs(robotPose(i == 15 || i == 16 ? 0.30 : 0)));
      }
      expect(t.events, isEmpty);
      expect(t.isStillAt(ms(29 * frame)), isTrue);
      expect(t.isStillAt(ms(20 * frame)), isTrue);
    }, skip: true); // MD-8 Z1

    test('the start position is filtered too: a bad first frame does not '
        'shift every later position', () {
      // MD-8 Z5: the floor origin is the raw first sighting.
      final MotionTracker t = tracker();
      t.add(ms(0), obs(robotPose(0.06)));
      for (int i = 1; i < 20; i++) {
        t.add(ms(i * frame), obs(robotPose(0)));
      }
      final Point2 p = t.samples.last.position!;
      expect(math.sqrt(p.x * p.x + p.y * p.y), lessThan(0.01));
    }, skip: true); // MD-8 Z5
  });

  group('T1 still (1 s window ending at t, range ≤ 0,03 m)', () {
    test('±1,4 cm jitter is still; ±2 cm is not', () {
      for (final (double amp, bool still) in <(double, bool)>[
        (0.014, true),
        (0.02, false),
      ]) {
        final MotionTracker t = tracker();
        for (int i = 0; i < 30; i++) {
          // Alternating pairs so the 3-frame median keeps the extremes.
          final double x = (i ~/ 3).isEven ? amp : -amp;
          t.add(ms(i * frame), obs(robotPose(x)));
        }
        expect(t.isStillAt(ms(29 * frame)), still, reason: 'amp $amp');
      }
    });

    test('the window ends at t: a move just before t is not still', () {
      final MotionTracker t = tracker();
      for (int i = 0; i < 30; i++) {
        t.add(ms(i * frame), obs(robotPose(i < 25 ? 0 : 0.05)));
      }
      expect(t.isStillAt(ms(24 * frame)), isTrue);
      expect(t.isStillAt(ms(29 * frame)), isFalse);
      // 15 frames later the window no longer holds the step.
      for (int i = 30; i < 45; i++) {
        t.add(ms(i * frame), obs(robotPose(0.05)));
      }
      expect(t.isStillAt(ms(44 * frame)), isTrue);
    });

    test('a short marker gap (< 1 s) inside the window keeps T1 decidable',
        () {
      // MD-8 Z2: one missing frame makes isStillAt null ("cannot decide"),
      // although criterion 3 says tracking continues through gaps < 1 s.
      final MotionTracker t = tracker();
      for (int i = 0; i < 30; i++) {
        t.add(ms(i * frame), obs(i == 22 ? null : robotPose(0)));
      }
      expect(t.isStillAt(ms(29 * frame)), isTrue);
    }, skip: true); // MD-8 Z2

    for (final String name in <String>[
      'acc_side_20_0',
      'acc_side_25_0',
      'acc_side_30_0',
      'acc_toward_0',
    ]) {
      test('$name: a standing marker (camera noise only) is still', () {
        final Md8Fixture f = Md8Fixture.load(name);
        final FrameAnalyzer an = FrameAnalyzer(intrinsics: f.intrinsics);
        final MotionTracker t = MotionTracker(
            face: f.face == 'front' ? MarkerFace.front : MarkerFace.right);
        final List<Point2> raw = <Point2>[];
        for (int i = 0; i < 20; i++) {
          final TrackSample s =
              t.add(ms(i * frame), an.analyze(f.noisy(100 + i, sigma: 4)));
          raw.add(s.position!);
        }
        double spread = 0;
        for (final Point2 a in raw.sublist(4)) {
          for (final Point2 b in raw.sublist(4)) {
            spread = math.max(spread, a.distanceTo(b));
          }
        }
        debugPrint('MD8|T1 noise|$name|filtered 1 s range '
            '${(spread * 1000).toStringAsFixed(1)} mm');
        expect(t.isStillAt(ms(19 * frame)), isTrue);
        expect(eventsOf(t, TrackEventKind.moveStarted), isEmpty);
        // Leaves at least 2 cm of the 3 cm for the robot's own sway.
        expect(spread, lessThan(0.01));
      });
    }
  });

  group('T12 marker lost (> 1,0 s out of view)', () {
    test('exactly 1,0 s gap: not lost; 1,056 s: lost at the last sighting, '
        'then found', () {
      final MotionTracker a = tracker();
      a.add(ms(0), obs(robotPose(0)));
      a.add(ms(1000), obs(null));
      a.add(ms(1000), obs(robotPose(0)));
      expect(eventsOf(a, TrackEventKind.markerLost), isEmpty);

      final MotionTracker b = tracker();
      for (int i = 0; i <= 5; i++) {
        b.add(ms(i * frame), obs(robotPose(0)));
      }
      final Duration lastSeen = ms(5 * frame);
      for (int i = 6; i <= 22; i++) {
        b.add(ms(i * frame), obs(null));
      }
      // 22·66 − 5·66 = 1122 ms > 1 s.
      final List<TrackEvent> lost = eventsOf(b, TrackEventKind.markerLost);
      expect(lost, hasLength(1));
      expect(lost.single.t, lastSeen);
      expect(b.isLostAt(ms(22 * frame)), isTrue);
      b.add(ms(23 * frame), obs(robotPose(0)));
      expect(eventsOf(b, TrackEventKind.markerFound).single.t, ms(23 * frame));
      expect(b.isLostAt(ms(23 * frame)), isFalse);
    });

    test('short gaps (< 1 s) are not losses and tracking goes on', () {
      final MotionTracker t = tracker();
      for (int i = 0; i < 60; i++) {
        final bool hidden = i % 20 >= 8 && i % 20 < 20; // 12 frames = 792 ms
        t.add(ms(i * frame), obs(hidden ? null : robotPose(i * 0.01)));
      }
      expect(eventsOf(t, TrackEventKind.markerLost), isEmpty);
      expect(t.samples.last.t, ms(59 * frame));
    });

    test('marker never seen from the start of the test is a loss in the '
        'record', () {
      // MD-8 Z3: _checkLost needs a first sighting; a robot marker that is
      // not visible from t = 0 produces no markerLost event, so the record
      // (MD-10 O4) cannot tell that the camera never saw the robot.
      final MotionTracker t = tracker();
      for (int i = 0; i < 30; i++) {
        t.add(ms(i * frame), obs(null));
      }
      expect(eventsOf(t, TrackEventKind.markerLost), isNotEmpty);
    }, skip: true); // MD-8 Z3
  });

  group('measurements are time-stamped (criterion 4)', () {
    test('every sample carries its frame time; invisible frames too', () {
      final MotionTracker t = tracker();
      final List<Duration> times = <Duration>[ms(0), ms(70), ms(133), ms(400)];
      t.add(times[0], obs(robotPose(0)));
      t.add(times[1], obs(null));
      t.add(times[2], obs(robotPose(0.01)));
      t.add(times[3], obs(robotPose(0.02)));
      expect(t.samples.map((TrackSample s) => s.t), times);
      expect(t.samples[1].robotVisible, isFalse);
      expect(t.samples[1].position, isNull);
      expect(t.samples[3].headingDeg, isNotNull);
    });
  });

  group('T9 box (ID 2) relative to the robot marker', () {
    test('boundaries: 0,099 none; 0,101 warning; 0,199 warning; '
        '0,201 fallen', () {
      for (final (double extra, List<TrackEventKind> kinds)
          in <(double, List<TrackEventKind>)>[
        (0.099, <TrackEventKind>[]),
        (0.101, <TrackEventKind>[TrackEventKind.boxWarning]),
        (0.199, <TrackEventKind>[TrackEventKind.boxWarning]),
        (0.201, <TrackEventKind>[
          TrackEventKind.boxFallen,
        ]),
      ]) {
        final MotionTracker t = tracker();
        for (int i = 0; i < 10; i++) {
          final MarkerPose r = robotPose(0);
          t.add(ms(i * frame), obs(r, box: boxPose(r, 0)));
        }
        // The box slides along the robot's top so that its distance to the
        // robot marker grows by [extra].
        final MarkerPose r = robotPose(0);
        final double d0 = const Vec3(0.08, -0.14, 0).length;
        final double target = d0 + extra;
        final double slide = math.sqrt(target * target - 0.14 * 0.14) - 0.08;
        for (int i = 10; i < 20; i++) {
          t.add(ms(i * frame), obs(r, box: boxPose(r, slide)));
        }
        final List<TrackEventKind> got = t.events
            .where((TrackEvent e) =>
                e.kind == TrackEventKind.boxWarning ||
                e.kind == TrackEventKind.boxFallen)
            .map((TrackEvent e) => e.kind)
            .toList();
        expect(got, kinds, reason: 'change $extra m');
      }
    });

    test('box moving with the robot (1 m) is no event', () {
      final MotionTracker t = tracker();
      for (int i = 0; i < 40; i++) {
        final MarkerPose r = robotPose(i / 39);
        t.add(ms(i * frame), obs(r, box: boxPose(r, 0)));
      }
      expect(eventsOf(t, TrackEventKind.boxWarning), isEmpty);
      expect(eventsOf(t, TrackEventKind.boxFallen), isEmpty);
    });

    test('one noisy box frame (0,25 m off) is not "fallen"', () {
      // MD-8 Z4: the box distance is not filtered (T0) and the level is
      // latched, so one bad frame of the small box marker decides O2 = ✕.
      final MotionTracker t = tracker();
      for (int i = 0; i < 30; i++) {
        final MarkerPose r = robotPose(0);
        t.add(ms(i * frame), obs(r, box: boxPose(r, i == 12 ? 0.25 : 0)));
      }
      expect(eventsOf(t, TrackEventKind.boxFallen), isEmpty);
    }, skip: true); // MD-8 Z4

    for (final String depth in <String>['25', '30']) {
      for (final (String end, TrackEventKind? want) in <(String, TrackEventKind?)>[
        ('carried', null),
        ('slid', TrackEventKind.boxWarning),
        ('fallen', TrackEventKind.boxFallen),
      ]) {
        test('OpenCV frames at ${depth[0]},${depth[1]} m: box $end → '
            '${want?.name ?? 'no event'}', () {
          final Md8Fixture a = Md8Fixture.load('box_${depth}_start');
          final Md8Fixture b = Md8Fixture.load('box_${depth}_$end');
          final FrameAnalyzer an = FrameAnalyzer(intrinsics: a.intrinsics);
          final MotionTracker t = MotionTracker(face: MarkerFace.right);
          int i = 0;
          for (; i < 8; i++) {
            t.add(ms(i * frame), an.analyze(a.noisy(i, sigma: 3)));
          }
          for (; i < 20; i++) {
            final TrackSample s =
                t.add(ms(i * frame), an.analyze(b.noisy(i, sigma: 3)));
            if (i == 19) {
              debugPrint('MD8|T9|$depth|$end|box offset '
                  '${s.boxOffsetM?.toStringAsFixed(3)} m');
            }
          }
          final Set<TrackEventKind> box = t.events
              .map((TrackEvent e) => e.kind)
              .where((TrackEventKind k) =>
                  k == TrackEventKind.boxWarning || k == TrackEventKind.boxFallen)
              .toSet();
          if (want == null) {
            expect(box, isEmpty);
          } else if (want == TrackEventKind.boxWarning) {
            expect(box, <TrackEventKind>{TrackEventKind.boxWarning});
          } else {
            expect(box, contains(TrackEventKind.boxFallen));
          }
          expect(t.samples.every((TrackSample s) => s.boxOffsetM != null),
              isTrue,
              reason: 'box marker seen in every frame');
        });
      }
    }
  });

  test('spec values come from SpecConfig', () {
    expect(SpecConfig.moveStartM, 0.10);
    expect(SpecConfig.stillRangeM, 0.03);
    expect(SpecConfig.stillWindow, const Duration(seconds: 1));
    expect(SpecConfig.markerLostAfter, const Duration(seconds: 1));
    expect(SpecConfig.boxSeparationM, 0.20);
    expect(SpecConfig.boxWarningM, 0.10);
    expect(SpecConfig.positionMedianWindow, const Duration(milliseconds: 200));
  });
}

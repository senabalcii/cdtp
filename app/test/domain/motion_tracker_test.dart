import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/marker_render.dart';

MarkerPose poseOf(SceneMarker m) => MarkerPose(m.rotation, m.position, 0);

/// Robot marker on the front face, facing a camera 2 m in front of the
/// robot. Moving forward = towards the camera (camera −z).
FrameObservation robotAt(double forwardM,
        {double leftM = 0, double yawDeg = 0, double dropM = 0, MarkerPose? box}) =>
    <int, MarkerPose>{
      MarkerIds.robot: poseOf(SceneMarker(
          0, 0.10, Vec3(leftM, 0.1 + dropM, 2.0 - forwardM),
          yawDeg: yawDeg)),
      if (box != null) MarkerIds.box: box,
    };

Duration ms(int v) => Duration(milliseconds: v);

const int frameMs = 66; // ~15 fps

/// Feeds [n] still frames from t = 0 so the floor frame is set up.
MotionTracker settled([MotionTracker? t, int n = 6]) {
  final MotionTracker m = t ?? MotionTracker();
  for (int i = 0; i < n; i++) {
    m.add(ms(i * frameMs), robotAt(0));
  }
  return m;
}

List<TrackEventKind> kinds(MotionTracker t) =>
    t.events.map((TrackEvent e) => e.kind).toList();

void main() {
  test('robot standing still: origin, heading 0, still after 1 s', () {
    final MotionTracker t = settled(null, 17);
    final TrackSample s = t.samples.last;
    expect(s.position!.x, closeTo(0, 1e-9));
    expect(s.position!.y, closeTo(0, 1e-9));
    expect(s.headingDeg, closeTo(0, 1e-6));
    expect(t.isStillAt(ms(16 * frameMs)), isTrue);
    expect(t.events, isEmpty);
    expect(t.samples, hasLength(17), reason: 'buffered frames are replayed');
  });

  test('1,0 m forward after a still start: x = 1,0; movement at 0,10 m', () {
    final MotionTracker t = settled();
    for (int i = 0; i <= 100; i++) {
      t.add(ms((6 + i) * frameMs), robotAt(i / 100));
    }
    expect(t.samples.last.position!.x, closeTo(0.99, 0.011));
    expect(t.samples.last.position!.y, closeTo(0, 1e-6));
    final TrackEvent start = t.events.single;
    expect(start.kind, TrackEventKind.moveStarted);
    expect(start.value, greaterThanOrEqualTo(SpecConfig.moveStartM));
  });

  test('backwards gives negative x; sideways gives y (robot left = +y)', () {
    final MotionTracker back = settled();
    for (int i = 0; i <= 10; i++) {
      back.add(ms((6 + i) * frameMs), robotAt(-i / 20));
    }
    expect(back.samples.last.position!.x, lessThan(-0.4));
    final MotionTracker side = settled();
    for (int i = 0; i <= 10; i++) {
      side.add(ms((6 + i) * frameMs), robotAt(0, leftM: i / 20));
    }
    expect(side.samples.last.position!.y, greaterThan(0.4));
    expect(side.samples.last.position!.x.abs(), lessThan(1e-6));
  });

  test('marker on the right face: robot forward is the viewer right', () {
    final MotionTracker t = MotionTracker(face: MarkerFace.right);
    for (int i = 0; i <= 15; i++) {
      final double x = i < 5 ? 0 : (i - 5) / 20;
      t.add(ms(i * frameMs), <int, MarkerPose>{
        MarkerIds.robot: poseOf(SceneMarker(0, 0.10, Vec3(x, 0.1, 2.0))),
      });
    }
    expect(t.samples.last.position!.x, closeTo(0.45, 1e-6));
  });

  test('turning left 30° gives heading +30°', () {
    final MotionTracker t = settled();
    expect(t.add(ms(400), robotAt(0, yawDeg: -30)).headingDeg, closeTo(30, 1e-6));
    expect(t.add(ms(466), robotAt(0, yawDeg: 45)).headingDeg, closeTo(-45, 1e-6));
  });

  test('T0: one- and two-frame jumps are ignored; a lasting one is not', () {
    final MotionTracker t = settled(null, 10);
    t.add(ms(10 * frameMs), robotAt(0.5));
    t.add(ms(11 * frameMs), robotAt(0.5));
    expect(t.samples.last.position!.x, closeTo(0, 1e-9));
    t.add(ms(12 * frameMs), robotAt(0));
    t.add(ms(13 * frameMs), robotAt(0));
    expect(t.samples.last.position!.x, closeTo(0, 1e-9));
    expect(t.events, isEmpty, reason: 'the jump must not start the movement');
    // A real move to 0,5 m is accepted after 0,3 s.
    for (int i = 14; i < 24; i++) {
      t.add(ms(i * frameMs), robotAt(0.5));
    }
    expect(t.samples.last.position!.x, closeTo(0.5, 1e-9));
    expect(kinds(t), <TrackEventKind>[TrackEventKind.moveStarted]);
  });

  test('start position is the median of the first 0,2 s', () {
    final MotionTracker t = MotionTracker();
    t.add(ms(0), robotAt(0.06)); // bad first frame
    for (int i = 1; i < 20; i++) {
      t.add(ms(i * frameMs), robotAt(0));
    }
    expect(t.samples.last.position!.x.abs(), lessThan(0.01));
  });

  test('T1: ±1 cm jitter is still; 5 cm/s creep is not', () {
    final MotionTracker jitter = MotionTracker();
    for (int i = 0; i <= 20; i++) {
      jitter.add(ms(i * frameMs), robotAt(i.isEven ? 0.01 : -0.005));
    }
    expect(jitter.isStillAt(ms(20 * frameMs)), isTrue);
    final MotionTracker creep = settled();
    for (int i = 0; i <= 20; i++) {
      creep.add(ms((6 + i) * frameMs), robotAt(0.05 * i * frameMs / 1000));
    }
    expect(creep.isStillAt(ms(26 * frameMs)), isFalse);
  });

  test('T1: a short gap is skipped; uncovered or long gaps are undecided',
      () {
    final MotionTracker t = settled();
    expect(t.isStillAt(ms(5 * frameMs)), isNull, reason: 'window not covered');
    for (int i = 6; i <= 22; i++) {
      t.add(ms(i * frameMs), i == 15 ? <int, MarkerPose>{} : robotAt(0));
    }
    expect(t.isStillAt(ms(22 * frameMs)), isTrue);
    // Last sighting long before t: undecided.
    expect(t.isStillAt(ms(22 * frameMs + 600)), isNull);
  });

  test('T12: lost after more than 1 s, then found; short gaps are fine', () {
    final MotionTracker t = settled();
    for (int i = 6; i <= 17; i++) {
      t.add(ms(i * frameMs), <int, MarkerPose>{}); // 0,79 s gap
    }
    t.add(ms(18 * frameMs), robotAt(0));
    expect(t.events, isEmpty);
    for (int i = 19; i <= 37; i++) {
      t.add(ms(i * frameMs), <int, MarkerPose>{});
    }
    expect(t.isLostAt(ms(37 * frameMs)), isTrue);
    expect(t.events.single.kind, TrackEventKind.markerLost);
    expect(t.events.single.t, ms(18 * frameMs), reason: 'last sighting');
    t.add(ms(38 * frameMs), robotAt(0));
    expect(t.events.last.kind, TrackEventKind.markerFound);
    expect(t.isLostAt(ms(38 * frameMs)), isFalse);
  });

  test('T12: never seen from the start is a loss from t = 0', () {
    final MotionTracker t = MotionTracker();
    for (int i = 0; i < 20; i++) {
      t.add(ms(i * frameMs), <int, MarkerPose>{});
    }
    expect(t.events.single.kind, TrackEventKind.markerLost);
    expect(t.events.single.t, Duration.zero);
    expect(t.samples, hasLength(20));
    expect(t.samples.every((TrackSample s) => !s.robotVisible), isTrue);
  });

  test('finish writes an open loss and ends tracking', () {
    final MotionTracker t = settled();
    t.add(ms(6 * frameMs), <int, MarkerPose>{});
    t.finish(ms(6 * frameMs + 1500));
    expect(kinds(t), <TrackEventKind>[
      TrackEventKind.markerLost,
      TrackEventKind.trackingEnded,
    ]);
    final int n = t.events.length;
    t.add(ms(10000), robotAt(0));
    t.finish(ms(11000));
    expect(t.events, hasLength(n));
  });

  test('T9: warning above 0,10 m, fallen above 0,20 m, after 0,3 s', () {
    MarkerPose boxAt(double dx) =>
        poseOf(SceneMarker(2, 0.06, Vec3(dx, 0.0, 2.0)));
    final MotionTracker t = MotionTracker();
    int i = 0;
    void feed(double dx, int n) {
      for (int k = 0; k < n; k++, i++) {
        t.add(ms(i * frameMs), robotAt(0, box: boxAt(dx)));
      }
    }

    feed(0, 8);
    feed(0.05, 6);
    expect(t.events, isEmpty);
    feed(0.2, 8); // +0,124 m
    expect(kinds(t), <TrackEventKind>[TrackEventKind.boxWarning]);
    feed(0.4, 8); // +0,31 m
    expect(kinds(t),
        <TrackEventKind>[TrackEventKind.boxWarning, TrackEventKind.boxFallen]);
    expect(t.samples.last.boxOffsetM, greaterThan(SpecConfig.boxSeparationM));
    expect(t.boxBaselineAt, Duration.zero);
  });

  test('T9: a short box glitch is ignored', () {
    final MotionTracker t = MotionTracker();
    for (int i = 0; i < 30; i++) {
      final double dx = (i == 12 || i == 13) ? 0.5 : 0;
      t.add(ms(i * frameMs),
          robotAt(0, box: poseOf(SceneMarker(2, 0.06, Vec3(dx, 0, 2.0)))));
    }
    expect(t.events, isEmpty);
  });

  test('height drop is reported (T10 camera fallback input)', () {
    final MotionTracker t = settled();
    // Camera y points down: +0.2 m camera y = 0.2 m lower.
    for (int i = 6; i <= 16; i++) {
      t.add(ms(i * frameMs), robotAt(0, dropM: 0.2));
    }
    expect(t.samples.last.height, closeTo(-0.2, 1e-6));
  });
}

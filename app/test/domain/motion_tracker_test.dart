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

void main() {
  const int frameMs = 66; // ~15 fps

  test('robot standing still: origin, heading 0, still after 1 s', () {
    final MotionTracker t = MotionTracker();
    TrackSample? s;
    for (int i = 0; i <= 16; i++) {
      s = t.add(ms(i * frameMs), robotAt(0));
    }
    expect(s!.position!.x, closeTo(0, 1e-9));
    expect(s.position!.y, closeTo(0, 1e-9));
    expect(s.headingDeg, closeTo(0, 1e-6));
    expect(t.isStillAt(ms(16 * frameMs)), isTrue);
    expect(t.events, isEmpty);
  });

  test('1,0 m forward: floor x = 1,0; movement starts at 0,10 m', () {
    final MotionTracker t = MotionTracker();
    TrackSample? s;
    for (int i = 0; i <= 100; i++) {
      s = t.add(ms(i * frameMs), robotAt(i / 100));
    }
    expect(s!.position!.x, closeTo(0.99, 0.011)); // median lags one frame
    expect(s.position!.y, closeTo(0, 1e-6));
    final TrackEvent start = t.events.single;
    expect(start.kind, TrackEventKind.moveStarted);
    expect(start.value, greaterThanOrEqualTo(SpecConfig.moveStartM));
    expect(start.t, ms(11 * frameMs)); // filtered 0,10 m one frame late
  });

  test('backwards gives negative x; sideways gives y (robot left = +y)', () {
    final MotionTracker back = MotionTracker();
    for (int i = 0; i <= 10; i++) {
      back.add(ms(i * frameMs), robotAt(-i / 20));
    }
    expect(back.samples.last.position!.x, lessThan(-0.4));
    final MotionTracker side = MotionTracker();
    for (int i = 0; i <= 10; i++) {
      // Robot faces the camera: its left is the camera's +x.
      side.add(ms(i * frameMs), robotAt(0, leftM: i / 20));
    }
    expect(side.samples.last.position!.y, greaterThan(0.4));
    expect(side.samples.last.position!.x.abs(), lessThan(1e-6));
  });

  test('marker on the right face: robot forward is the viewer right', () {
    final MotionTracker t = MotionTracker(face: MarkerFace.right);
    for (int i = 0; i <= 10; i++) {
      t.add(ms(i * frameMs), <int, MarkerPose>{
        MarkerIds.robot:
            poseOf(SceneMarker(0, 0.10, Vec3(i / 10, 0.1, 2.0))),
      });
    }
    expect(t.samples.last.position!.x, closeTo(0.9, 1e-6));
  });

  test('turning left 30° gives heading +30°', () {
    final MotionTracker t = MotionTracker();
    t.add(ms(0), robotAt(0));
    expect(t.add(ms(66), robotAt(0, yawDeg: -30)).headingDeg, closeTo(30, 1e-6));
    expect(t.add(ms(132), robotAt(0, yawDeg: 45)).headingDeg, closeTo(-45, 1e-6));
  });

  test('T0: a one-frame jump is filtered out', () {
    final MotionTracker t = MotionTracker();
    for (int i = 0; i < 10; i++) {
      t.add(ms(i * frameMs), robotAt(0));
    }
    final TrackSample spike = t.add(ms(10 * frameMs), robotAt(0.5));
    expect(spike.position!.x, closeTo(0, 1e-9));
    expect(t.add(ms(11 * frameMs), robotAt(0)).position!.x, closeTo(0, 1e-9));
    expect(t.events, isEmpty, reason: 'the spike must not start the movement');
  });

  test('T1: ±1 cm jitter is still; 5 cm/s creep is not', () {
    final MotionTracker jitter = MotionTracker();
    for (int i = 0; i <= 20; i++) {
      jitter.add(ms(i * frameMs), robotAt(i.isEven ? 0.01 : -0.005));
    }
    expect(jitter.isStillAt(ms(20 * frameMs)), isTrue);
    final MotionTracker creep = MotionTracker();
    for (int i = 0; i <= 20; i++) {
      creep.add(ms(i * frameMs), robotAt(0.05 * i * frameMs / 1000));
    }
    expect(creep.isStillAt(ms(20 * frameMs)), isFalse);
  });

  test('T1: undecided while the window is not covered or marker is lost', () {
    final MotionTracker t = MotionTracker();
    t.add(ms(0), robotAt(0));
    t.add(ms(66), robotAt(0));
    expect(t.isStillAt(ms(66)), isNull);
    for (int i = 2; i <= 16; i++) {
      t.add(ms(i * frameMs), i == 10 ? <int, MarkerPose>{} : robotAt(0));
    }
    expect(t.isStillAt(ms(16 * frameMs)), isNull);
  });

  test('T12: lost after more than 1 s, then found; short gaps are fine', () {
    final MotionTracker t = MotionTracker();
    t.add(ms(0), robotAt(0));
    for (int i = 1; i <= 12; i++) {
      t.add(ms(i * frameMs), <int, MarkerPose>{}); // 0,79 s gap
    }
    t.add(ms(13 * frameMs), robotAt(0));
    expect(t.events, isEmpty);
    for (int i = 14; i <= 32; i++) {
      t.add(ms(i * frameMs), <int, MarkerPose>{});
    }
    expect(t.isLostAt(ms(32 * frameMs)), isTrue);
    expect(t.events.single.kind, TrackEventKind.markerLost);
    expect(t.events.single.t, ms(13 * frameMs), reason: 'last sighting');
    t.add(ms(33 * frameMs), robotAt(0));
    expect(t.events.last.kind, TrackEventKind.markerFound);
    expect(t.isLostAt(ms(33 * frameMs)), isFalse);
  });

  test('T9: box warning above 0,10 m, fallen above 0,20 m, once each', () {
    MarkerPose boxAt(double dx) =>
        poseOf(SceneMarker(2, 0.06, Vec3(dx, 0.0, 2.0)));
    final MotionTracker t = MotionTracker();
    t.add(ms(0), robotAt(0, box: boxAt(0)));
    t.add(ms(66), robotAt(0, box: boxAt(0.05)));
    expect(t.events, isEmpty);
    t.add(ms(132), robotAt(0, box: boxAt(0.15)));
    t.add(ms(198), robotAt(0, box: boxAt(0.16)));
    expect(t.events.map((TrackEvent e) => e.kind), <TrackEventKind>[TrackEventKind.boxWarning]);
    t.add(ms(264), robotAt(0, box: boxAt(0.35)));
    t.add(ms(330), robotAt(0, box: boxAt(0.40)));
    expect(t.events.map((TrackEvent e) => e.kind),
        <TrackEventKind>[TrackEventKind.boxWarning, TrackEventKind.boxFallen]);
    expect(t.samples.last.boxOffsetM, greaterThan(SpecConfig.boxSeparationM));
  });

  test('height drop is reported (T10 camera fallback input)', () {
    final MotionTracker t = MotionTracker();
    t.add(ms(0), robotAt(0));
    // Camera y points down: +0.2 m camera y = 0.2 m lower.
    for (int i = 1; i <= 3; i++) {
      t.add(ms(i * frameMs), robotAt(0, dropM: 0.2));
    }
    expect(t.samples.last.height, closeTo(-0.2, 1e-6));
  });
}

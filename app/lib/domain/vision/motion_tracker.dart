import 'dart:math' as math;

import '../../core/spec_config.dart';
import 'geometry.dart';
import 'marker_pose.dart';

/// Marker ids (docs/ekip-talepleri.md M1, M2, M4).
abstract final class MarkerIds {
  static const int robot = 0;
  static const int station = 1;
  static const int box = 2;
}

/// Which face of the robot carries its marker (ekip-talepleri M5). Decides
/// the robot's forward direction in the marker frame.
enum MarkerFace {
  front,
  back,
  left,
  right;

  /// Robot forward in marker coordinates (x right, y up, z out of the
  /// marker). Seen from outside, the robot's front is on the viewer's right
  /// for a marker on the right face, and on the viewer's left for the left
  /// face.
  Vec3 get forwardInMarker => switch (this) {
        MarkerFace.front => const Vec3(0, 0, 1),
        MarkerFace.back => const Vec3(0, 0, -1),
        MarkerFace.left => const Vec3(-1, 0, 0),
        MarkerFace.right => const Vec3(1, 0, 0),
      };
}

/// Floor coordinates fixed at the test start: origin at the robot marker's
/// start position, x = robot forward at start, y = robot left, both in
/// the floor plane (normal = the robot marker's up axis at start).
class FloorFrame {
  FloorFrame._(this.origin, this.up, this.forward, this.left);

  /// From the robot marker's pose at the start.
  factory FloorFrame.fromPose(MarkerPose start, MarkerFace face) {
    final Vec3 up = start.yAxis.normalized();
    final Vec3 fwdCam = start.rotation * face.forwardInMarker;
    final Vec3 fwd = (fwdCam - up * fwdCam.dot(up)).normalized();
    return FloorFrame._(start.translation, up, fwd, up.cross(fwd));
  }

  final Vec3 origin;
  final Vec3 up;
  final Vec3 forward;
  final Vec3 left;

  /// Camera point → floor (x forward, y left), metres.
  Point2 toFloor(Vec3 p) {
    final Vec3 d = p - origin;
    return Point2(d.dot(forward), d.dot(left));
  }

  /// Height above the start position along [up], metres.
  double heightOf(Vec3 p) => (p - origin).dot(up);

  /// Robot heading in degrees relative to the start (counter-clockwise
  /// seen from above = positive = turning left), from its marker pose.
  double? headingDeg(MarkerPose pose, MarkerFace face) {
    final Vec3 f = pose.rotation * face.forwardInMarker;
    final double x = f.dot(forward);
    final double y = f.dot(left);
    if (x * x + y * y < 1e-6) {
      return null;
    }
    return math.atan2(y, x) * 180 / math.pi;
  }
}

/// Markers seen in one analysis frame (id → pose).
typedef FrameObservation = Map<int, MarkerPose>;

/// Tracker output for one frame (T0 filtered).
class TrackSample {
  const TrackSample({
    required this.t,
    required this.robotVisible,
    this.position,
    this.headingDeg,
    this.height,
    this.boxOffsetM,
  });

  /// Test time of the frame.
  final Duration t;
  final bool robotVisible;

  /// Filtered floor position (x forward, y left), metres; null when the
  /// robot marker is not visible.
  final Point2? position;
  final double? headingDeg;

  /// Height change of the robot marker since the start, metres.
  final double? height;

  /// Box-to-robot distance change since the start (T9), metres.
  final double? boxOffsetM;
}

enum TrackEventKind {
  /// T2: first time ≥ [SpecConfig.moveStartM] from the start.
  moveStarted,

  /// T12: robot marker out of view for more than
  /// [SpecConfig.markerLostAfter]; [TrackEvent.t] is the last sighting.
  markerLost,

  /// Robot marker seen again after a [markerLost].
  markerFound,

  /// T9: box moved [SpecConfig.boxWarningM]…[SpecConfig.boxSeparationM]
  /// relative to the robot (information).
  boxWarning,

  /// T9: box separated from the robot by more than
  /// [SpecConfig.boxSeparationM].
  boxFallen,
}

class TrackEvent {
  const TrackEvent(this.kind, this.t, {this.value});

  final TrackEventKind kind;
  final Duration t;

  /// Distance (moveStarted, box events) in metres, if any.
  final double? value;

  @override
  String toString() => '$kind@${t.inMilliseconds}ms';
}

/// Turns per-frame marker poses into filtered floor positions and events
/// (MD-8: T0, T1, T2, T9, T12). Pure Dart; times are test times.
class MotionTracker {
  MotionTracker({this.face = MarkerFace.front});

  final MarkerFace face;

  FloorFrame? _floor;
  double? _boxBaseline;
  final List<(Duration, Point2, double)> _raw = <(Duration, Point2, double)>[];
  final List<TrackSample> _samples = <TrackSample>[];
  final List<TrackEvent> _events = <TrackEvent>[];
  Duration? _lastSeen;
  bool _lostReported = false;
  bool _moved = false;
  int _boxLevel = 0; // 0 ok, 1 warning, 2 fallen

  FloorFrame? get floor => _floor;
  List<TrackSample> get samples => List<TrackSample>.unmodifiable(_samples);
  List<TrackEvent> get events => List<TrackEvent>.unmodifiable(_events);

  /// Whether the robot marker has been out of view for longer than
  /// [SpecConfig.markerLostAfter] at [t].
  bool isLostAt(Duration t) {
    final Duration? seen = _lastSeen;
    return seen == null || t - seen > SpecConfig.markerLostAfter;
  }

  /// Feeds one analysis frame at test time [t].
  TrackSample add(Duration t, FrameObservation markers) {
    final MarkerPose? robot = markers[MarkerIds.robot];
    _checkLost(t);
    if (robot == null) {
      final TrackSample s = TrackSample(t: t, robotVisible: false);
      _samples.add(s);
      return s;
    }
    final FloorFrame floor = _floor ??= FloorFrame.fromPose(robot, face);
    if (_lostReported) {
      _lostReported = false;
      _events.add(TrackEvent(TrackEventKind.markerFound, t));
    }
    _lastSeen = t;
    _raw.add((t, floor.toFloor(robot.translation), floor.heightOf(robot.translation)));
    final (Point2 pos, double height) = _median(t);

    if (!_moved) {
      final double d = math.sqrt(pos.x * pos.x + pos.y * pos.y);
      if (d >= SpecConfig.moveStartM) {
        _moved = true;
        _events.add(TrackEvent(TrackEventKind.moveStarted, t, value: d));
      }
    }

    double? boxOffset;
    final MarkerPose? box = markers[MarkerIds.box];
    if (box != null) {
      final double dist = (box.translation - robot.translation).length;
      final double base = _boxBaseline ??= dist;
      boxOffset = (dist - base).abs();
      final int level = boxOffset > SpecConfig.boxSeparationM
          ? 2
          : boxOffset > SpecConfig.boxWarningM
              ? 1
              : 0;
      if (level > _boxLevel) {
        _boxLevel = level;
        _events.add(TrackEvent(
            level == 2 ? TrackEventKind.boxFallen : TrackEventKind.boxWarning, t,
            value: boxOffset));
      }
    }

    final TrackSample s = TrackSample(
      t: t,
      robotVisible: true,
      position: pos,
      headingDeg: floor.headingDeg(robot, face),
      height: height,
      boxOffsetM: boxOffset,
    );
    _samples.add(s);
    return s;
  }

  void _checkLost(Duration t) {
    final Duration? seen = _lastSeen;
    if (seen != null && !_lostReported && t - seen > SpecConfig.markerLostAfter) {
      _lostReported = true;
      _events.add(TrackEvent(TrackEventKind.markerLost, seen));
    }
  }

  /// T0: median of the raw positions in the last
  /// [SpecConfig.positionMedianWindow], over an odd number of frames.
  (Point2, double) _median(Duration t) {
    final Duration from = t - SpecConfig.positionMedianWindow;
    final List<(Duration, Point2, double)> win = <(Duration, Point2, double)>[
      for (final (Duration, Point2, double) r in _raw)
        if (r.$1 >= from) r,
    ];
    // Keep the buffer short.
    _raw.removeWhere(((Duration, Point2, double) r) => r.$1 < from);
    if (win.length.isEven && win.length > 1) {
      win.removeAt(0);
    }
    double med(Iterable<double> v) {
      final List<double> s = v.toList()..sort();
      return s[s.length ~/ 2];
    }

    return (
      Point2(med(win.map((r) => r.$2.x)), med(win.map((r) => r.$2.y))),
      med(win.map((r) => r.$3)),
    );
  }

  /// T1: whether the robot was still in the [SpecConfig.stillWindow]
  /// ending at [t]: every filtered position in the window within
  /// [SpecConfig.stillRangeM] of each other, the marker visible through the
  /// window and the window covered by frames. Null when it cannot be
  /// decided (marker lost, too few frames).
  bool? isStillAt(Duration t) {
    final Duration from = t - SpecConfig.stillWindow;
    final List<TrackSample> win = <TrackSample>[
      for (final TrackSample s in _samples)
        if (s.t >= from && s.t <= t) s,
    ];
    if (win.length < 2 || win.any((TrackSample s) => !s.robotVisible)) {
      return null;
    }
    // The window must really be covered: first frame near its start.
    if (win.first.t - from > SpecConfig.markerLostAfter ~/ 4) {
      return null;
    }
    double maxSq = 0;
    for (int i = 0; i < win.length; i++) {
      for (int j = i + 1; j < win.length; j++) {
        final Point2 d = win[i].position! - win[j].position!;
        maxSq = math.max(maxSq, d.x * d.x + d.y * d.y);
      }
    }
    return math.sqrt(maxSq) <= SpecConfig.stillRangeM;
  }
}

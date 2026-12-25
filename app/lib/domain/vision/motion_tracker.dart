import 'dart:math' as math;

import '../../core/spec_config.dart';
import 'geometry.dart';
import 'marker_pose.dart';

/// Marker ids (docs/ekip-talepleri.md M1, M2, M4).
abstract final class MarkerIds {
  /// The robot. After the analyzer (robot_body.dart) this id carries the
  /// robot's pose seen from any of its faces, in the front marker's terms.
  static const int robot = 0;
  static const int station = 1;
  static const int box = 2;

  /// The robot's other faces (cube, MD-19): right, back, left.
  static const int robotRight = 3;
  static const int robotBack = 4;
  static const int robotLeft = 5;

  /// Face carrying each robot marker id.
  static const Map<int, MarkerFace> robotFaces = <int, MarkerFace>{
    robot: MarkerFace.front,
    robotRight: MarkerFace.right,
    robotBack: MarkerFace.back,
    robotLeft: MarkerFace.left,
  };

  static bool isRobot(int id) => robotFaces.containsKey(id);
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
  factory FloorFrame.fromPose(MarkerPose start, MarkerFace face) =>
      FloorFrame.fromAxes(start.translation, start.yAxis,
          start.rotation * face.forwardInMarker);

  /// From a start position, an up direction and the robot's forward
  /// direction (camera coordinates); forward is projected on the floor.
  factory FloorFrame.fromAxes(Vec3 origin, Vec3 upAxis, Vec3 forwardCam) {
    final Vec3 up = upAxis.normalized();
    final Vec3 fwd = (forwardCam - up * forwardCam.dot(up)).normalized();
    return FloorFrame._(origin, up, fwd, up.cross(fwd));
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

  /// Camera-measured tilt of the robot: angle between its up axis and the
  /// start's up direction, degrees (T10 camera fallback).
  double tiltDegOf(MarkerPose pose) =>
      math.acos(pose.yAxis.normalized().dot(up).clamp(-1.0, 1.0)) * 180 / math.pi;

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
    this.tiltDeg,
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

  /// Robot tilt seen by the camera in this frame (unfiltered), degrees.
  final double? tiltDeg;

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

  /// [MotionTracker.finish]: end of tracking; closes an open marker loss.
  trackingEnded,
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
///
/// - T0: 0,2 s median, then jumps larger than [SpecConfig.jumpRejectM]
///   that last less than [SpecConfig.jumpRejectFor] are ignored.
/// - The floor frame and the start position come from the median of the
///   first [SpecConfig.positionMedianWindow] after the first sighting
///   (review MD-8 Z5); frames until then are replayed once it is known.
/// - T9: box distance filtered like positions; the baseline is the median
///   of its first 0,2 s; a level counts after [SpecConfig.jumpRejectFor].
class MotionTracker {
  MotionTracker({this.face = MarkerFace.front});

  final MarkerFace face;

  FloorFrame? _floor;
  final List<(Duration, FrameObservation)> _startBuffer =
      <(Duration, FrameObservation)>[];
  Duration? _firstSeen;
  FloorFrame? _provisional;

  final List<(Duration, Point2, double)> _raw = <(Duration, Point2, double)>[];
  Point2? _accepted;
  double? _acceptedHeight;
  Duration? _jumpSince;

  final List<(Duration, double)> _boxRaw = <(Duration, double)>[];
  final List<(Duration, double)> _boxBaseRaw = <(Duration, double)>[];
  double? _boxBaseline;
  Duration? _boxBaselineAt;
  int _boxLevel = 0; // 0 ok, 1 warning, 2 fallen
  int _boxCandidate = 0;
  Duration? _boxCandidateSince;

  final List<TrackSample> _samples = <TrackSample>[];
  final List<TrackEvent> _events = <TrackEvent>[];
  Duration? _lastSeen;
  bool _lostReported = false;
  bool _moved = false;
  bool _finished = false;

  FloorFrame? get floor => _floor;
  List<TrackSample> get samples => List<TrackSample>.unmodifiable(_samples);
  List<TrackEvent> get events => List<TrackEvent>.unmodifiable(_events);

  /// Test time the box baseline was taken (T9); null before.
  Duration? get boxBaselineAt => _boxBaselineAt;

  /// Whether the robot marker has been out of view for longer than
  /// [SpecConfig.markerLostAfter] at [t] (also when never seen and the
  /// test is older than that).
  bool isLostAt(Duration t) {
    final Duration seen = _lastSeen ?? Duration.zero;
    return t - seen > SpecConfig.markerLostAfter;
  }

  /// Feeds one analysis frame at test time [t].
  TrackSample add(Duration t, FrameObservation markers) {
    if (_finished) {
      return TrackSample(t: t, robotVisible: markers.containsKey(MarkerIds.robot));
    }
    final MarkerPose? robot = markers[MarkerIds.robot];
    _checkLost(t, robot != null);
    if (robot != null) {
      if (_lostReported) {
        _lostReported = false;
        _events.add(TrackEvent(TrackEventKind.markerFound, t));
      }
      _lastSeen = t;
    }
    if (_floor == null) {
      if (robot == null && _firstSeen == null) {
        // Not seen yet: an invisible sample right away (review MD-8 Z9).
        final TrackSample s = TrackSample(t: t, robotVisible: false);
        _samples.add(s);
        return s;
      }
      _firstSeen ??= t;
      _startBuffer.add((t, markers));
      if (t - _firstSeen! >= SpecConfig.positionMedianWindow) {
        return _replayStart()!;
      }
      // Samples of these frames are added when they are replayed; until
      // then the position is given in a provisional frame from the first
      // sighting.
      if (robot == null) {
        return TrackSample(t: t, robotVisible: false);
      }
      final FloorFrame provisional =
          _provisional ??= FloorFrame.fromPose(robot, face);
      return TrackSample(
        t: t,
        robotVisible: true,
        position: provisional.toFloor(robot.translation),
        headingDeg: provisional.headingDeg(robot, face),
        height: provisional.heightOf(robot.translation),
        tiltDeg: provisional.tiltDegOf(robot),
      );
    }
    return _process(t, markers);
  }

  /// Ends tracking at [end]: an open loss (or a marker never seen) is
  /// written, then [TrackEventKind.trackingEnded].
  void finish(Duration end) {
    if (_finished) {
      return;
    }
    _checkLost(end, false);
    // Sightings of less than 0,2 s before the end still become samples
    // (review MD-8 Z9).
    if (_floor == null && _startBuffer.isNotEmpty) {
      _replayStart();
    }
    _finished = true;
    _events.add(TrackEvent(TrackEventKind.trackingEnded, end));
  }

  /// Builds the floor frame from the start buffer and processes the
  /// buffered frames; returns the last sample.
  TrackSample? _replayStart() {
    _floor = _buildFloor();
    // The start position is already a median: begin the jump filter there
    // (review MD-8 Z8).
    _accepted = const Point2(0, 0);
    _acceptedHeight = 0;
    TrackSample? last;
    for (final (Duration bt, FrameObservation bo) in _startBuffer) {
      last = _process(bt, bo);
    }
    _startBuffer.clear();
    return last;
  }

  FloorFrame _buildFloor() {
    final List<MarkerPose> poses = <MarkerPose>[
      for (final (Duration bt, FrameObservation bo) in _startBuffer)
        if (bo[MarkerIds.robot] != null &&
            bt - _firstSeen! <= SpecConfig.positionMedianWindow)
          bo[MarkerIds.robot]!,
    ];
    Vec3 sumY = Vec3.zero;
    Vec3 sumF = Vec3.zero;
    for (final MarkerPose p in poses) {
      sumY = sumY + p.yAxis;
      sumF = sumF + p.rotation * face.forwardInMarker;
    }
    final Vec3 origin = _median3(<Vec3>[for (final MarkerPose p in poses) p.translation]);
    return FloorFrame.fromAxes(origin, sumY.normalized(), sumF.normalized());
  }

  static Vec3 _median3(List<Vec3> v) => Vec3(
        _med(v.map((Vec3 p) => p.x)),
        _med(v.map((Vec3 p) => p.y)),
        _med(v.map((Vec3 p) => p.z)),
      );

  static double _med(Iterable<double> values) {
    final List<double> s = values.toList()..sort();
    return s[s.length ~/ 2];
  }

  TrackSample _process(Duration t, FrameObservation markers) {
    final FloorFrame floor = _floor!;
    final MarkerPose? robot = markers[MarkerIds.robot];
    if (robot == null) {
      final TrackSample s = TrackSample(t: t, robotVisible: false);
      _samples.add(s);
      return s;
    }
    _raw.add((t, floor.toFloor(robot.translation), floor.heightOf(robot.translation)));
    final (Point2 med, double medHeight) = _median(t);
    final (Point2 pos, double height) = _rejectJumps(t, med, medHeight);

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
      boxOffset = _boxStep(t, (box.translation - robot.translation).length);
    }

    final TrackSample s = TrackSample(
      t: t,
      robotVisible: true,
      position: pos,
      headingDeg: floor.headingDeg(robot, face),
      height: height,
      tiltDeg: floor.tiltDegOf(robot),
      boxOffsetM: boxOffset,
    );
    _samples.add(s);
    return s;
  }

  /// T0 second stage: hold the last accepted position while a jump larger
  /// than [SpecConfig.jumpRejectM] has lasted less than
  /// [SpecConfig.jumpRejectFor].
  (Point2, double) _rejectJumps(Duration t, Point2 p, double h) {
    final Point2? a = _accepted;
    if (a == null || p.distanceTo(a) <= SpecConfig.jumpRejectM) {
      _accepted = p;
      _acceptedHeight = h;
      _jumpSince = null;
      return (p, h);
    }
    final Duration since = _jumpSince ??= t;
    if (t - since >= SpecConfig.jumpRejectFor) {
      _accepted = p;
      _acceptedHeight = h;
      _jumpSince = null;
      return (p, h);
    }
    return (a, _acceptedHeight!);
  }

  /// T9 on the filtered box distance; returns the change from the baseline.
  double? _boxStep(Duration t, double dist) {
    final Duration from = t - SpecConfig.positionMedianWindow;
    _boxRaw.add((t, dist));
    _boxRaw.removeWhere(((Duration, double) r) => r.$1 < from);
    final List<double> win = <double>[for (final (Duration, double) r in _boxRaw) r.$2];
    if (win.length.isEven && win.length > 1) {
      win.removeAt(0);
    }
    final double filtered = _med(win);
    if (_boxBaseline == null) {
      _boxBaseRaw.add((t, dist));
      if (t - _boxBaseRaw.first.$1 < SpecConfig.positionMedianWindow) {
        // Baseline not final yet: offset against the frames so far, no
        // events.
        return (filtered -
                _med(_boxBaseRaw.map(((Duration, double) r) => r.$2)))
            .abs();
      }
      _boxBaseline = _med(_boxBaseRaw.map(((Duration, double) r) => r.$2));
      _boxBaselineAt = _boxBaseRaw.first.$1;
    }
    final double offset = (filtered - _boxBaseline!).abs();
    final int level = offset > SpecConfig.boxSeparationM
        ? 2
        : offset > SpecConfig.boxWarningM
            ? 1
            : 0;
    if (level != _boxCandidate) {
      _boxCandidate = level;
      _boxCandidateSince = t;
    }
    if (level > _boxLevel &&
        t - (_boxCandidateSince ?? t) >= SpecConfig.jumpRejectFor) {
      _boxLevel = level;
      _events.add(TrackEvent(
          level == 2 ? TrackEventKind.boxFallen : TrackEventKind.boxWarning,
          _boxCandidateSince!,
          value: offset));
    }
    return offset;
  }

  void _checkLost(Duration t, bool seenNow) {
    if (_lostReported || seenNow) {
      return;
    }
    final Duration seen = _lastSeen ?? Duration.zero;
    if (t - seen > SpecConfig.markerLostAfter) {
      _lostReported = true;
      _events.add(TrackEvent(TrackEventKind.markerLost, seen));
    }
  }

  /// T0 first stage: median of the raw positions in the last
  /// [SpecConfig.positionMedianWindow], over an odd number of frames.
  (Point2, double) _median(Duration t) {
    final Duration from = t - SpecConfig.positionMedianWindow;
    _raw.removeWhere(((Duration, Point2, double) r) => r.$1 < from);
    final List<(Duration, Point2, double)> win =
        List<(Duration, Point2, double)>.of(_raw);
    if (win.length.isEven && win.length > 1) {
      win.removeAt(0);
    }
    return (
      Point2(_med(win.map(((Duration, Point2, double) r) => r.$2.x)),
          _med(win.map(((Duration, Point2, double) r) => r.$2.y))),
      _med(win.map(((Duration, Point2, double) r) => r.$3)),
    );
  }

  /// T1: whether the robot was still in the [SpecConfig.stillWindow]
  /// ending at [t]: all filtered positions seen in the window within
  /// [SpecConfig.stillRangeM] of each other (largest pairwise distance).
  /// Frames without the marker are skipped (gaps < 1 s, review MD-8 Z2).
  /// Null when it cannot be decided: fewer than two sightings, the window
  /// start or end not covered within [SpecConfig.stillCoverageGap], or a
  /// gap between sightings longer than [SpecConfig.markerLostAfter].
  bool? isStillAt(Duration t) {
    final Duration from = t - SpecConfig.stillWindow;
    final List<TrackSample> win = <TrackSample>[
      for (final TrackSample s in _samples)
        if (s.t >= from && s.t <= t && s.robotVisible && s.position != null) s,
    ];
    if (win.length < 2) {
      return null;
    }
    if (win.first.t - from > SpecConfig.stillCoverageGap ||
        t - win.last.t > SpecConfig.stillCoverageGap) {
      return null;
    }
    for (int i = 1; i < win.length; i++) {
      if (win[i].t - win[i - 1].t > SpecConfig.markerLostAfter) {
        return null;
      }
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

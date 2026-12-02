import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/camera_config.dart';
import '../../core/spec_config.dart';
import '../../data/camera/camera_service.dart';
import '../../domain/vision/analysis_worker.dart';
import '../../domain/calibration/calibration.dart';
import '../../domain/vision/frame_analyzer.dart';
import '../../domain/vision/geometry.dart';
import '../../domain/vision/gray_image.dart';
import '../../domain/vision/marker_pose.dart';
import '../../domain/vision/motion_tracker.dart';

/// Analyses one frame; returns null when it is skipped (worker busy).
typedef FrameAnalyzeFn = Future<FrameObservation?>? Function(GrayImage img);

/// A running analysis and how to stop it.
typedef AnalyzerHandle = ({
  FrameAnalyzeFn analyze,
  Future<void> Function() close,
  bool Function() isAlive,
});

/// Creates the analysis for frames of a given size, marker sizes and
/// horizontal field of view (degrees).
typedef AnalyzerFactory = Future<AnalyzerHandle> Function(
    int width, int height, MarkerSizes sizes, double horizontalFovDeg);

/// Marker tracking during a test (MD-8): analysis frames from the
/// recorder → marker poses (background isolate) → [MotionTracker]. Keeps
/// the samples and events of the test for the record (MD-11) and tells S4
/// when the robot marker is out of view (T12).
class TrackingController extends ChangeNotifier {
  TrackingController({
    AnalyzerFactory? analyzerFactory,
    MarkerFace face = MarkerFace.front,
    MarkerSizes sizes = const MarkerSizes(),
    double horizontalFovDeg = CameraConfig.defaultHorizontalFovDeg,
  })  : _factory = analyzerFactory ?? isolateAnalyzer,
        _face = face,
        _sizes = sizes,
        _fov = horizontalFovDeg;

  final AnalyzerFactory _factory;
  MarkerFace _face;
  MarkerSizes _sizes;
  double _fov;

  MarkerFace get face => _face;
  MarkerSizes get sizes => _sizes;
  double get horizontalFovDeg => _fov;

  /// Uses the calibrated marker size, face and field of view (MD-7) from
  /// the next frame on. Not while a test runs.
  void configure({
    required MarkerFace face,
    required MarkerSizes sizes,
    required double horizontalFovDeg,
    Vec3? stationMarker,
  }) {
    if (_active) {
      return;
    }
    _stationReference = stationMarker;
    final bool restart = sizes.robot != _sizes.robot ||
        sizes.box != _sizes.box ||
        sizes.station != _sizes.station ||
        horizontalFovDeg != _fov;
    _face = face;
    _sizes = sizes;
    _fov = horizontalFovDeg;
    if (restart) {
      final AnalyzerHandle? old = _handle;
      _handle = null;
      _size = null;
      if (old != null) {
        unawaited(old.close());
      }
    }
  }

  MotionTracker _tracker = MotionTracker();
  AnalyzerHandle? _handle;
  Future<void>? _starting;
  (int, int)? _size;
  Duration _latest = Duration.zero;
  bool _active = false;
  bool _disposed = false;
  int _framesAnalysed = 0;
  int _generation = 0;
  Vec3? _stationReference;
  bool _stationMoved = false;

  /// The station marker is more than [CalibrationLimits.stationShiftM]
  /// away from where it was at calibration: the station or the phone moved
  /// (MD-7). Set during a test, cleared by [begin].
  bool get stationMoved => _stationMoved;

  MotionTracker get tracker => _tracker;

  /// Test time of the newest frame seen.
  Duration get latest => _latest;

  int get framesAnalysed => _framesAnalysed;

  /// Robot marker out of view for longer than [SpecConfig.markerLostAfter]
  /// (also when it was never seen after that long into the test).
  Duration? _unreadableSince;
  int _restarts = 0;

  /// Worker restarts after which the analysis is reported unavailable.
  static const int maxRestarts = 3;

  /// Frames cannot be analysed (unknown pixel format) for more than
  /// [SpecConfig.markerLostAfter]: S4 says so instead of "marker not seen"
  /// (review MD-8 Ö11).
  bool get analysisUnavailable {
    final Duration? since = _unreadableSince;
    return _active &&
        (_restarts > maxRestarts ||
            (since != null && _latest - since > SpecConfig.markerLostAfter));
  }

  bool get markerLost =>
      _active &&
      _latest > SpecConfig.markerLostAfter &&
      _tracker.isLostAt(_latest);

  TrackSample? get lastSample {
    final List<TrackSample> s = _tracker.samples;
    for (int i = s.length - 1; i >= 0; i--) {
      if (s[i].robotVisible) {
        return s[i];
      }
    }
    return null;
  }

  /// A new test starts: forget the previous track.
  void begin() {
    _generation++;
    _tracker = MotionTracker(face: _face);
    _latest = Duration.zero;
    _framesAnalysed = 0;
    _stationMoved = false;
    _unreadableSince = null;
    _restarts = 0;
    _active = true;
    _notify();
  }

  /// The test ended; the track stays readable.
  void end() {
    if (_active) {
      _tracker.finish(_latest);
    }
    _active = false;
    _notify();
  }

  /// Frame callback from the recorder (CameraTestRecorder.onFrame).
  void onFrame(CameraFrame frame, Duration t) {
    if (!_active || _disposed) {
      return;
    }
    if (t > _latest) {
      _latest = t;
    }
    final GrayImage? img = frame.gray;
    if (img == null) {
      _unreadableSince ??= t;
      _notifyIfLostChanged();
      return;
    }
    _unreadableSince = null;
    final AnalyzerHandle? handle = _handle;
    if (handle == null || _size != (img.width, img.height)) {
      if (_restarts <= maxRestarts) {
        _startAnalyzer(img.width, img.height);
      }
      _notifyIfLostChanged();
      return;
    }
    if (!handle.isAlive()) {
      // The worker died (review MD-8 Ö3): start a new one, give up after
      // a few tries and say so on S4.
      _handle = null;
      _size = null;
      _restarts++;
      _notifyIfLostChanged();
      return;
    }
    final Future<FrameObservation?>? result = handle.analyze(img);
    if (result == null) {
      _notifyIfLostChanged();
      return; // Busy: frame dropped.
    }
    final int generation = _generation;
    unawaited(result.then((FrameObservation? obs) {
      if (obs == null ||
          generation != _generation ||
          _disposed ||
          !_active) {
        return;
      }
      _framesAnalysed++;
      _tracker.add(t, obs);
      final Vec3? ref = _stationReference;
      final MarkerPose? station = obs[MarkerIds.station];
      if (ref != null && station != null && !_stationMoved) {
        _stationMoved =
            (station.translation - ref).length > CalibrationLimits.stationShiftM;
      }
      _notify();
    }));
  }

  void _startAnalyzer(int width, int height) {
    if (_starting != null) {
      return;
    }
    final AnalyzerHandle? old = _handle;
    _handle = null;
    if (old != null) {
      unawaited(old.close());
    }
    _size = (width, height);
    _starting =
        _factory(width, height, _sizes, _fov).then((AnalyzerHandle h) {
      _starting = null;
      if (_disposed) {
        unawaited(h.close());
      } else {
        _handle = h;
      }
    }, onError: (Object _) {
      _starting = null; // Tried again on the next frame.
      _size = null;
    });
  }

  bool _wasLost = false;

  void _notifyIfLostChanged() {
    final bool lost = markerLost || analysisUnavailable;
    if (lost != _wasLost) {
      _wasLost = lost;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) {
      _wasLost = markerLost || analysisUnavailable;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    final AnalyzerHandle? h = _handle;
    _handle = null;
    if (h != null) {
      unawaited(h.close());
    }
    super.dispose();
  }

  /// Default analysis: a background isolate; intrinsics from the field of
  /// view (device lens data or the default, MD-7).
  static Future<AnalyzerHandle> isolateAnalyzer(int width, int height,
      MarkerSizes sizes, double horizontalFovDeg) async {
    final AnalysisWorker worker = await AnalysisWorker.start(
      intrinsics: CameraIntrinsics.fromFov(
        width: width,
        height: height,
        horizontalFovDeg: horizontalFovDeg,
      ),
      sizes: sizes,
    );
    return (
      analyze: worker.analyze,
      close: worker.close,
      isAlive: () => !worker.isClosed,
    );
  }
}

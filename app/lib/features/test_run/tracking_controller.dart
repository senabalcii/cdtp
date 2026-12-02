import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/camera_config.dart';
import '../../core/spec_config.dart';
import '../../data/camera/camera_service.dart';
import '../../domain/vision/analysis_worker.dart';
import '../../domain/vision/frame_analyzer.dart';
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

/// Creates the analysis for frames of a given size.
typedef AnalyzerFactory = Future<AnalyzerHandle> Function(
    int width, int height, MarkerSizes sizes);

/// Marker tracking during a test (MD-8): analysis frames from the
/// recorder → marker poses (background isolate) → [MotionTracker]. Keeps
/// the samples and events of the test for the record (MD-11) and tells S4
/// when the robot marker is out of view (T12).
class TrackingController extends ChangeNotifier {
  TrackingController({
    AnalyzerFactory? analyzerFactory,
    this.face = MarkerFace.front,
    this.sizes = const MarkerSizes(),
  }) : _factory = analyzerFactory ?? isolateAnalyzer;

  final AnalyzerFactory _factory;
  final MarkerFace face;
  final MarkerSizes sizes;

  MotionTracker _tracker = MotionTracker();
  AnalyzerHandle? _handle;
  Future<void>? _starting;
  (int, int)? _size;
  Duration _latest = Duration.zero;
  bool _active = false;
  bool _disposed = false;
  int _framesAnalysed = 0;
  int _generation = 0;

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
    _tracker = MotionTracker(face: face);
    _latest = Duration.zero;
    _framesAnalysed = 0;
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
    _starting = _factory(width, height, sizes).then((AnalyzerHandle h) {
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

  /// Default analysis: a background isolate with intrinsics from the
  /// default field of view (MD-7 replaces them with calibrated ones).
  static Future<AnalyzerHandle> isolateAnalyzer(
      int width, int height, MarkerSizes sizes) async {
    final AnalysisWorker worker = await AnalysisWorker.start(
      intrinsics: CameraIntrinsics.fromFov(
        width: width,
        height: height,
        horizontalFovDeg: CameraConfig.defaultHorizontalFovDeg,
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

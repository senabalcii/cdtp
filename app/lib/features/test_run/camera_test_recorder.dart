import 'package:flutter/foundation.dart';

import '../../core/camera_config.dart';
import '../../data/camera/camera_service.dart';
import '../../domain/camera/frame_log.dart';
import '../../domain/task/test_task.dart';
import 'test_recorder.dart';

/// What one test recording produced (sealed into the record by MD-11).
class RecordingResult {
  const RecordingResult({
    required this.videoPath,
    required this.videoOffset,
    required this.frameCount,
    required this.averageFps,
    required this.longestGap,
    required this.gapCount,
  });

  final String videoPath;

  /// Test time of the first video frame (see [FrameLog.videoOffset]).
  final Duration? videoOffset;
  final int frameCount;
  final double? averageFps;
  final Duration longestGap;
  final int gapCount;
}

/// Records the test video with [camera] and time-stamps every analysis
/// frame relative to the test start (MD-6).
class CameraTestRecorder extends ChangeNotifier
    implements TestRecorder, RecorderFailures {
  CameraTestRecorder(this.camera) {
    camera.addListener(_onCamera);
  }

  final CameraService camera;

  /// Receives each analysis frame with its test time (tracker, MD-8).
  void Function(CameraFrame frame, Duration testTime)? onFrame;

  @override
  void Function(Object error)? onFailure;

  /// Between a successful start and stop.
  bool _active = false;
  bool _interrupted = false;

  FrameLog? _log;
  RecordingResult? _result;
  bool _disposed = false;

  /// Statistics of the running (or last) recording.
  FrameLog? get log => _log;

  /// Result of the last finished recording.
  RecordingResult? get result => _result;

  @override
  Future<void> start(TestRun run) async {
    final FrameLog log = FrameLog(
      testStartedAt: run.startedAt,
      gapWarning: CameraConfig.frameGapWarning,
      fpsWindow: CameraConfig.fpsWindow,
    );
    _log = log;
    _result = null;
    _interrupted = false;
    await camera.startRecording(
      onStarted: log.videoStarted,
      onFrame: (CameraFrame frame) {
        final Duration t = log.frame(frame.receivedAt);
        onFrame?.call(frame, t);
      },
    );
    _active = true;
    _notify();
  }

  @override
  Future<void> stop(TestRun run) async {
    final FrameLog? log = _log;
    final bool wasActive = _active;
    _active = false;
    if (log == null || !wasActive) {
      return; // Never started: start already reported the error.
    }
    if (_interrupted || !camera.isRecording) {
      throw StateError('Kayıt test sırasında kesildi');
    }
    final String path = await camera.stopRecording();
    _result = RecordingResult(
      videoPath: path,
      videoOffset: log.videoOffset,
      frameCount: log.frameCount,
      averageFps: log.averageFps,
      longestGap: log.longestGap,
      gapCount: log.gapCount,
    );
    _notify();
  }

  void _onCamera() {
    if (_active && !_interrupted && !camera.isRecording) {
      _interrupted = true;
      onFailure?.call(StateError('Kayıt test sırasında kesildi'));
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    camera.removeListener(_onCamera);
    super.dispose();
  }
}

import 'package:flutter/widgets.dart';

import '../../domain/vision/gray_image.dart';

/// Camera availability as the screens see it (MD-6).
enum CameraStatus {
  /// Not opened yet.
  idle,

  /// Opening the camera (permission prompt may be showing).
  opening,

  /// Preview running, ready to record.
  ready,

  /// The user refused camera access.
  denied,

  /// No usable camera or it failed to open.
  failed,
}

/// One analysis frame from the camera stream. [image] is the platform
/// image (a `CameraImage` from the camera plugin); the tracker (MD-8)
/// reads it. [receivedAt] is the phone time the frame arrived.
class CameraFrame {
  const CameraFrame({
    required this.receivedAt,
    required this.width,
    required this.height,
    this.image,
    this.gray,
  });

  final DateTime receivedAt;
  final int width;
  final int height;
  final Object? image;

  /// Luminance of the frame for the marker tracker (MD-8); null when the
  /// format could not be read.
  final GrayImage? gray;
}

/// Camera used for the test video and the analysis frames. One video
/// recording at a time; while it runs, every preview frame is also given
/// to the frame callback.
abstract class CameraService implements Listenable {
  CameraStatus get status;

  /// Short Turkish explanation when [status] is denied or failed.
  String? get errorText;

  bool get isRecording;

  /// Size of the recorded video, once known.
  Size? get videoSize;

  /// Opens the camera (asks for permission the first time). Safe to call
  /// again after a failure or after [close].
  Future<void> open();

  /// Releases the camera (screen left or app in the background).
  Future<void> close();

  /// Live preview, or null when the camera is not ready.
  Widget? buildPreview();

  /// Starts the video file and the frame stream. [onStarted] is called
  /// with the phone time when the recording has really started.
  Future<void> startRecording({
    required void Function(CameraFrame frame) onFrame,
    required void Function(DateTime startedAt) onStarted,
  });

  /// Stops the recording and returns the video file path.
  Future<String> stopRecording();

  /// Frames without recording (calibration, MD-7). Not while recording.
  Future<void> startFrameStream(void Function(CameraFrame frame) onFrame);

  Future<void> stopFrameStream();

  bool get isStreaming;

  void dispose();
}

/// Mixin with the [Listenable] plumbing shared by the implementations.
mixin CameraNotifier on ChangeNotifier {
  bool _disposedNotifier = false;

  @protected
  void changed() {
    if (!_disposedNotifier) {
      notifyListeners();
    }
  }

  @protected
  void markDisposed() => _disposedNotifier = true;
}

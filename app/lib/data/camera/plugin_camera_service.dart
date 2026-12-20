import 'dart:async';

import 'package:camera/camera.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'camera_service.dart';
import 'frame_to_gray.dart';

/// [CameraService] on the `camera` plugin: back camera, 720p, no audio.
/// `startVideoRecording(onAvailable:)` gives the analysis frames while the
/// video is written (ADR-010). Needs a real device; tests use a fake.
class PluginCameraService extends ChangeNotifier
    with CameraNotifier
    implements CameraService {
  PluginCameraService({DateTime Function()? now})
      : _now = now ?? (() => clock.now());

  final DateTime Function() _now;
  CameraController? _controller;
  CameraStatus _status = CameraStatus.idle;
  String? _errorText;
  bool _recording = false;
  Future<void>? _opening;

  /// Bumped by [close]: an [open] that finishes after a close discards its
  /// controller (review MD-6 Ö1).
  int _generation = 0;

  /// Controller error present when the recording started; only a new
  /// error counts as an interruption.
  String? _errorAtStart;

  @override
  CameraStatus get status => _status;

  @override
  String? get errorText => _errorText;

  @override
  bool get isRecording => _recording;

  @override
  Size? get videoSize => _controller?.value.previewSize;

  @override
  Future<void> open() => _opening ??= _open().whenComplete(() => _opening = null);

  Future<void> _open() async {
    if (_status == CameraStatus.ready && _controller != null) {
      return;
    }
    final int generation = _generation;
    _set(CameraStatus.opening, null);
    try {
      final List<CameraDescription> cameras = await availableCameras();
      if (cameras.isEmpty) {
        _set(CameraStatus.failed, 'Telefonda kamera bulunamadı.');
        return;
      }
      final CameraDescription back = cameras.firstWhere(
        (CameraDescription c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final CameraController controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: defaultTargetPlatform == TargetPlatform.iOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      if (generation != _generation) {
        await controller.dispose();
        return;
      }
      final CameraController? old = _controller;
      _controller = controller;
      controller.addListener(_onController);
      await old?.dispose();
      _set(CameraStatus.ready, null);
    } on CameraException catch (e) {
      if (generation != _generation) {
        return;
      }
      if (_isDenied(e.code)) {
        _set(CameraStatus.denied,
            'Kamera izni verilmedi. Test videosu ve ölçümler için kameraya '
            'izin verin.');
      } else {
        _set(CameraStatus.failed, 'Kamera açılamadı (${e.code}).');
      }
    } catch (e) {
      if (generation != _generation) {
        return;
      }
      _set(CameraStatus.failed, 'Kamera açılamadı.');
    }
  }

  static bool _isDenied(String code) =>
      code == 'CameraAccessDenied' ||
      code == 'CameraAccessDeniedWithoutPrompt' ||
      code == 'CameraAccessRestricted' ||
      code == 'cameraPermission';

  /// The platform stopped a running recording (storage full, camera taken
  /// by another app, error): report it through [isRecording].
  void _onController() {
    final CameraController? c = _controller;
    if (c == null || !_recording) {
      return;
    }
    final bool newError =
        c.value.hasError && c.value.errorDescription != _errorAtStart;
    if (!c.value.isRecordingVideo || newError) {
      _recording = false;
      changed();
      // Reset the controller so the next test starts on a clean camera
      // (review MD-6 Ö14).
      unawaited(close().then((_) => open()));
    }
  }

  @override
  Future<void> close() async {
    _generation++;
    final CameraController? controller = _controller;
    _controller = null;
    final bool wasRecording = _recording;
    _recording = false;
    _streaming = false;
    if (_status != CameraStatus.denied) {
      _set(CameraStatus.idle, null);
    }
    controller?.removeListener(_onController);
    try {
      if (wasRecording) {
        // Finish the file before releasing the camera (review MD-6 Ö12).
        await controller?.stopVideoRecording();
      }
    } catch (_) {
      // The file may be incomplete; the test reports the interruption.
    }
    try {
      await controller?.dispose();
    } catch (_) {
      // Already released.
    }
  }

  @override
  Widget? buildPreview() {
    final CameraController? controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return null;
    }
    return CameraPreview(controller);
  }

  @override
  Future<void> startRecording({
    required void Function(CameraFrame frame) onFrame,
    required void Function(DateTime startedAt) onStarted,
  }) async {
    final CameraController? controller = _controller;
    if (controller == null || _status != CameraStatus.ready) {
      throw StateError('Kamera hazır değil');
    }
    if (_recording) {
      throw StateError('Kayıt zaten sürüyor');
    }
    final int generation = _generation;
    _errorAtStart = controller.value.errorDescription;
    await controller.startVideoRecording(
      onAvailable: (CameraImage image) => onFrame(CameraFrame(
        receivedAt: _now(),
        width: image.width,
        height: image.height,
        image: image,
        gray: grayFromCameraImage(image),
      )),
    );
    if (generation != _generation || !identical(controller, _controller)) {
      // Closed while starting (review MD-6 Ö11).
      throw StateError('Kamera kayıt başlarken kapandı');
    }
    _recording = true;
    onStarted(_now());
    changed();
  }

  bool _streaming = false;

  @override
  bool get isStreaming => _streaming;

  @override
  Future<void> startFrameStream(
      void Function(CameraFrame frame) onFrame) async {
    final CameraController? controller = _controller;
    if (controller == null || _status != CameraStatus.ready || _recording) {
      throw StateError('Kamera hazır değil');
    }
    if (_streaming) {
      return;
    }
    await controller.startImageStream((CameraImage image) => onFrame(
          CameraFrame(
            receivedAt: _now(),
            width: image.width,
            height: image.height,
            image: image,
            gray: grayFromCameraImage(image),
          ),
        ));
    _streaming = true;
  }

  @override
  Future<void> stopFrameStream() async {
    final CameraController? controller = _controller;
    if (!_streaming) {
      return;
    }
    _streaming = false;
    try {
      await controller?.stopImageStream();
    } catch (_) {
      // Camera already closed.
    }
  }

  @override
  Future<String> stopRecording() async {
    final CameraController? controller = _controller;
    if (controller == null || !_recording) {
      throw StateError('Kayıt yok');
    }
    controller.removeListener(_onController);
    _recording = false;
    changed();
    try {
      final XFile file = await controller.stopVideoRecording();
      return file.path;
    } finally {
      controller.addListener(_onController);
    }
  }

  void _set(CameraStatus status, String? error) {
    _status = status;
    _errorText = error;
    changed();
  }

  @override
  void dispose() {
    markDisposed();
    final CameraController? controller = _controller;
    _controller = null;
    unawaited(controller?.dispose().catchError((Object _) {}));
    super.dispose();
  }
}

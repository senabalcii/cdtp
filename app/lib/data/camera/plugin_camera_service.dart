import 'dart:async';

import 'package:camera/camera.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'camera_service.dart';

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
      final CameraController? old = _controller;
      _controller = controller;
      await old?.dispose();
      _set(CameraStatus.ready, null);
    } on CameraException catch (e) {
      if (_isDenied(e.code)) {
        _set(CameraStatus.denied,
            'Kamera izni verilmedi. Test videosu ve ölçümler için kameraya '
            'izin verin.');
      } else {
        _set(CameraStatus.failed, 'Kamera açılamadı (${e.code}).');
      }
    } catch (e) {
      _set(CameraStatus.failed, 'Kamera açılamadı.');
    }
  }

  static bool _isDenied(String code) =>
      code == 'CameraAccessDenied' ||
      code == 'CameraAccessDeniedWithoutPrompt' ||
      code == 'CameraAccessRestricted' ||
      code == 'cameraPermission';

  @override
  Future<void> close() async {
    final CameraController? controller = _controller;
    _controller = null;
    _recording = false;
    if (_status != CameraStatus.denied) {
      _set(CameraStatus.idle, null);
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
    await controller.startVideoRecording(
      onAvailable: (CameraImage image) => onFrame(CameraFrame(
        receivedAt: _now(),
        width: image.width,
        height: image.height,
        image: image,
      )),
    );
    _recording = true;
    onStarted(_now());
    changed();
  }

  @override
  Future<String> stopRecording() async {
    final CameraController? controller = _controller;
    if (controller == null || !_recording) {
      throw StateError('Kayıt yok');
    }
    _recording = false;
    changed();
    final XFile file = await controller.stopVideoRecording();
    return file.path;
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

import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:cdtp_app/data/device/device_services.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:flutter/widgets.dart';

/// Camera double: status is set by the test, frames are pushed by hand.
class FakeCameraService extends ChangeNotifier
    with CameraNotifier
    implements CameraService {
  FakeCameraService({
    this.openResult = CameraStatus.ready,
    this.failStart = false,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Status [open] ends in.
  CameraStatus openResult;
  bool failStart;
  final DateTime Function() _now;

  CameraStatus _status = CameraStatus.idle;
  bool _recording = false;
  int openCalls = 0;
  int closeCalls = 0;
  int stopCalls = 0;
  void Function(CameraFrame frame)? _onFrame;

  @override
  CameraStatus get status => _status;

  @override
  String? get errorText => switch (_status) {
        CameraStatus.denied => 'Kamera izni verilmedi.',
        CameraStatus.failed => 'Kamera açılamadı.',
        _ => null,
      };

  @override
  bool get isRecording => _recording;

  @override
  Size? get videoSize => const Size(1280, 720);

  void setStatus(CameraStatus s) {
    _status = s;
    changed();
  }

  @override
  Future<void> open() async {
    openCalls++;
    setStatus(openResult);
  }

  @override
  Future<void> close() async {
    closeCalls++;
    _recording = false;
    if (_status != CameraStatus.denied) {
      setStatus(CameraStatus.idle);
    }
  }

  @override
  Widget? buildPreview() => _status == CameraStatus.ready
      ? const ColoredBox(
          key: Key('fakePreview'), color: Color(0xFF336699))
      : null;

  @override
  Future<void> startRecording({
    required void Function(CameraFrame frame) onFrame,
    required void Function(DateTime startedAt) onStarted,
  }) async {
    if (failStart || _status != CameraStatus.ready) {
      throw StateError('Kamera hazır değil');
    }
    _recording = true;
    _onFrame = onFrame;
    onStarted(_now());
    changed();
  }

  /// Delivers one frame stamped with the current time.
  void frame({GrayImage? gray}) => _onFrame?.call(CameraFrame(
        receivedAt: _now(),
        width: gray?.width ?? 1280,
        height: gray?.height ?? 720,
        gray: gray,
      ));

  bool _streaming = false;
  void Function(CameraFrame frame)? _onStreamFrame;

  @override
  bool get isStreaming => _streaming;

  @override
  Future<void> startFrameStream(
      void Function(CameraFrame frame) onFrame) async {
    if (_status != CameraStatus.ready || _recording) {
      throw StateError('Kamera hazır değil');
    }
    _streaming = true;
    _onStreamFrame = onFrame;
  }

  @override
  Future<void> stopFrameStream() async {
    _streaming = false;
    _onStreamFrame = null;
  }

  /// Delivers one stream (non-recording) frame.
  void streamFrame({GrayImage? gray}) => _onStreamFrame?.call(CameraFrame(
        receivedAt: _now(),
        width: gray?.width ?? 1280,
        height: gray?.height ?? 720,
        gray: gray,
      ));

  @override
  Future<String> stopRecording() async {
    stopCalls++;
    if (!_recording) {
      throw StateError('Kayıt yok');
    }
    _recording = false;
    _onFrame = null;
    changed();
    return '/tmp/test-video.mp4';
  }

  @override
  void dispose() {
    markDisposed();
    super.dispose();
  }
}

class FakeDeviceServices implements DeviceServices {
  FakeDeviceServices({this.free = 10 * 1000 * 1000 * 1000, this.fov});

  int? free;
  double? fov;

  @override
  Future<double?> horizontalFovDeg() async => fov;
  int settingsOpened = 0;

  @override
  Future<int?> freeBytes() async => free;

  @override
  Future<void> openAppSettings() async => settingsOpened++;
}

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../core/camera_config.dart';
import '../data/camera/camera_service.dart';
import '../data/robot/robot_connection.dart';
import '../domain/vision/frame_analyzer.dart';
import '../domain/vision/geometry.dart';
import '../domain/vision/gray_image.dart';
import '../domain/vision/marker_pose.dart';
import '../domain/vision/motion_tracker.dart';
import '../features/test_run/tracking_controller.dart';
import 'demo_robot.dart';
import 'demo_world.dart';

/// Everything the demo mode swaps in (ADR-015). Chosen by entering the
/// address `demo` (any port) in the connection settings.
class DemoKit {
  DemoKit({DemoWorld? world}) : world = world ?? DemoWorld();

  /// Host name that selects the demo robot.
  static const String host = 'demo';

  final DemoWorld world;
  late final DemoCameraService camera = DemoCameraService(world);

  static bool isDemo(Uri? uri) => uri?.host == host;

  /// [fallback] for real addresses, the demo robot for [host].
  RobotConnector connector(RobotConnector fallback) => (Uri uri) =>
      isDemo(uri) ? Future<RobotConnection>.value(DemoRobotConnection(world)) : fallback(uri);

  /// Marker analysis that reports the scripted poses (no image analysis).
  Future<AnalyzerHandle> analyzerFactory(
          int width, int height, MarkerSizes sizes, double fov) async =>
      (
        analyze: (GrayImage _) => Future<FrameObservation?>.value(
            world.sceneNow().observation()),
        close: () async {},
        isAlive: () => true,
      );

  void dispose() => camera.dispose();
}

/// Camera for the demo mode: ready at once, frames at 15 fps, a drawn
/// preview of the scripted scene, and a small placeholder video file.
class DemoCameraService extends ChangeNotifier
    with CameraNotifier
    implements CameraService {
  DemoCameraService(this.world);

  final DemoWorld world;
  static const Duration framePeriod = Duration(milliseconds: 66);
  static final GrayImage _blank = GrayImage(64, 36, Uint8List(64 * 36));

  CameraStatus _status = CameraStatus.idle;
  bool _recording = false;
  bool _streaming = false;
  Timer? _frames;

  @override
  CameraStatus get status => _status;

  @override
  String? get errorText => null;

  @override
  bool get isRecording => _recording;

  @override
  bool get isStreaming => _streaming;

  @override
  Size? get videoSize => const Size(1280, 720);

  @override
  Future<void> open() async {
    _status = CameraStatus.ready;
    changed();
  }

  @override
  Future<void> close() async {
    if (_recording) {
      return;
    }
    _stopFrames();
    _streaming = false;
    _status = CameraStatus.idle;
    changed();
  }

  @override
  Widget? buildPreview() =>
      _status == CameraStatus.ready ? DemoPreview(world: world) : null;

  void _startFrames(void Function(CameraFrame frame) onFrame) {
    _stopFrames();
    _frames = Timer.periodic(framePeriod, (_) {
      onFrame(CameraFrame(
        receivedAt: world.now(),
        width: _blank.width,
        height: _blank.height,
        gray: _blank,
      ));
    });
  }

  void _stopFrames() {
    _frames?.cancel();
    _frames = null;
  }

  @override
  Future<void> startRecording({
    required void Function(CameraFrame frame) onFrame,
    required void Function(DateTime startedAt) onStarted,
  }) async {
    if (_status != CameraStatus.ready) {
      throw StateError('Kamera hazır değil');
    }
    _streaming = false;
    _recording = true;
    onStarted(world.now());
    _startFrames(onFrame);
    changed();
  }

  @override
  Future<String> stopRecording() async {
    if (!_recording) {
      throw StateError('Kayıt yok');
    }
    _recording = false;
    _stopFrames();
    changed();
    final Directory dir = await getTemporaryDirectory();
    final File f = File(
        '${dir.path}/demo-${world.now().millisecondsSinceEpoch}.mp4');
    await f.writeAsString('CDTP demo modu: gerçek video yok.\n');
    return f.path;
  }

  @override
  Future<void> startFrameStream(
      void Function(CameraFrame frame) onFrame) async {
    if (_status != CameraStatus.ready || _recording) {
      throw StateError('Kamera hazır değil');
    }
    _streaming = true;
    _startFrames(onFrame);
  }

  @override
  Future<void> stopFrameStream() async {
    if (_recording) {
      return;
    }
    _streaming = false;
    _stopFrames();
  }

  @override
  void dispose() {
    _stopFrames();
    markDisposed();
    super.dispose();
  }
}

/// Drawn camera view of the demo scene: the three markers projected with
/// the default field of view.
class DemoPreview extends StatefulWidget {
  const DemoPreview({super.key, required this.world});

  final DemoWorld world;

  @override
  State<DemoPreview> createState() => _DemoPreviewState();
}

class _DemoPreviewState extends State<DemoPreview> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(DemoCameraService.framePeriod, (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Demo kamera görüntüsü',
        child: CustomPaint(
          key: const Key('demoPreview'),
          painter: _ScenePainter(widget.world.sceneNow()),
          child: const SizedBox.expand(),
        ),
      );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene);

  final DemoScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF3A4048));
    if (size.width < 10 || size.height < 10) {
      return;
    }
    final CameraIntrinsics k = CameraIntrinsics.fromFov(
      width: size.width.round(),
      height: size.height.round(),
      horizontalFovDeg: CameraConfig.defaultHorizontalFovDeg,
    );
    // Floor below the marker height.
    final double floorY = k.project(const Vec3(0, 0.3, 3)).y;
    canvas.drawRect(Rect.fromLTRB(0, floorY, size.width, size.height),
        Paint()..color = const Color(0xFF545B63));
    final Map<int, MarkerPose> obs = scene.observation();
    final List<(int, String, double)> markers = <(int, String, double)>[
      (MarkerIds.station, 'İstasyon', MarkerSizes.defaultSideM),
      (MarkerIds.robot, 'Robot', MarkerSizes.defaultSideM),
      (MarkerIds.box, 'Kutu', MarkerSizes.defaultSideM),
    ];
    for (final (int id, String label, double side) in markers) {
      final MarkerPose? p = obs[id];
      if (p == null || p.translation.z < 0.2) {
        continue;
      }
      _marker(canvas, k, p, side, label);
    }
    final TextPainter tag = TextPainter(
      text: const TextSpan(
        text: 'DEMO KAMERA',
        style: TextStyle(
            color: Color(0xFFFFD54F), fontSize: 13, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tag.paint(canvas, const Offset(10, 8));
  }

  void _marker(Canvas canvas, CameraIntrinsics k, MarkerPose p, double side,
      String label) {
    List<Offset> quad(double h) => <Offset>[
          for (final Point2 c in <Point2>[
            Point2(-h, h),
            Point2(h, h),
            Point2(h, -h),
            Point2(-h, -h),
          ])
            () {
              final Point2 q =
                  k.project(p.rotation * Vec3(c.x, c.y, 0) + p.translation);
              return Offset(q.x, q.y);
            }(),
        ];
    final double h = side / 2;
    canvas.drawPath(Path()..addPolygon(quad(h * 8 / 6), true),
        Paint()..color = const Color(0xFFF2F2F2));
    canvas.drawPath(Path()..addPolygon(quad(h), true),
        Paint()..color = const Color(0xFF111111));
    canvas.drawPath(Path()..addPolygon(quad(h * 0.45), true),
        Paint()..color = const Color(0xFFF2F2F2));
    final List<Offset> outer = quad(h * 8 / 6);
    final TextPainter t = TextPainter(
      text: TextSpan(
          text: label,
          style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 12)),
      textDirection: TextDirection.ltr,
    )..layout();
    final double bottom = outer.map((Offset o) => o.dy).reduce((double a, double b) => a > b ? a : b);
    final double cx = outer.map((Offset o) => o.dx).reduce((double a, double b) => a + b) / 4;
    t.paint(canvas, Offset(cx - t.width / 2, bottom + 4));
  }

  @override
  bool shouldRepaint(_ScenePainter old) => true;
}

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'data/camera/camera_service.dart';
import 'data/camera/plugin_camera_service.dart';
import 'data/robot/robot_connection.dart';
import 'data/robot/robot_scanner.dart';
import 'demo/demo_camera.dart';
import 'features/connection/connection_screen.dart';
import 'features/connection/robot_link_controller.dart';

/// Root widget of the CDTP evaluation app.
class CdtpApp extends StatefulWidget {
  const CdtpApp({
    super.key,
    this.themeMode = ThemeMode.system,
    this.linkController,
    this.camera,
    this.scanner = const BleRobotScanner(),
  });

  final ThemeMode themeMode;

  /// Robot link; tests inject a controller with a fake connector. When null
  /// the app creates (and disposes) one that uses Bluetooth LE.
  final RobotLinkController? linkController;

  /// Camera; tests may inject a fake. When null the app uses the camera
  /// plugin (MD-6).
  final CameraService? camera;

  /// Bluetooth scan for the settings screen; tests inject a fake.
  final RobotScanner scanner;

  @override
  State<CdtpApp> createState() => _CdtpAppState();
}

class _CdtpAppState extends State<CdtpApp> {
  /// Demo robot and camera, used when the address is `demo` (ADR-015).
  final DemoKit _demo = DemoKit();
  late final RobotLinkController _link = widget.linkController ??
      RobotLinkController(connector: _demo.connector(connectBle));
  late final CameraService _camera = widget.camera ?? PluginCameraService();

  @override
  void initState() {
    super.initState();
    unawaited(_link.loadSavedAddress());
  }

  @override
  void dispose() {
    if (widget.linkController == null) {
      _link.dispose();
    }
    if (widget.camera == null) {
      _camera.dispose();
    }
    _demo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CDTP Değerlendirme',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: widget.themeMode,
      locale: const Locale('tr'),
      supportedLocales: const <Locale>[Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ConnectionScreen(
          controller: _link,
          camera: _camera,
          demo: _demo,
          scanner: widget.scanner,
        ),
    );
  }
}

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/connection/connection_screen.dart';
import 'features/connection/robot_link_controller.dart';

/// Root widget of the CDTP evaluation app.
class CdtpApp extends StatefulWidget {
  const CdtpApp({
    super.key,
    this.themeMode = ThemeMode.system,
    this.linkController,
  });

  final ThemeMode themeMode;

  /// Robot link; tests inject a controller with a fake connector. When null
  /// the app creates (and disposes) one that uses WebSocket.
  final RobotLinkController? linkController;

  @override
  State<CdtpApp> createState() => _CdtpAppState();
}

class _CdtpAppState extends State<CdtpApp> {
  late final RobotLinkController _link =
      widget.linkController ?? RobotLinkController();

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
      home: ConnectionScreen(controller: _link),
    );
  }
}

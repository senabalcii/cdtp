import 'package:material_ui/material_ui.dart';

import '../../core/robot_config.dart';
import '../connection/robot_link_controller.dart';

/// Bağlantı ayarları (MD-17, ADR-008): the robot's address, port and path.
/// Nothing is pre-filled; the values come from the robot team.
class ConnectionSettingsScreen extends StatefulWidget {
  const ConnectionSettingsScreen({super.key, required this.controller});

  final RobotLinkController controller;

  @override
  State<ConnectionSettingsScreen> createState() =>
      _ConnectionSettingsScreenState();
}

class _ConnectionSettingsScreenState extends State<ConnectionSettingsScreen> {
  final TextEditingController _host = TextEditingController();
  final TextEditingController _port = TextEditingController();
  final TextEditingController _path = TextEditingController();

  String? _hostError;
  String? _portError;
  String? _pathError;

  /// Keeps a saved `wss://` endpoint secure when it is edited and saved again.
  String _scheme = 'ws';

  @override
  void initState() {
    super.initState();
    final Uri? saved = parseRobotAddress(widget.controller.addressText);
    if (saved != null) {
      _scheme = saved.scheme;
      _host.text = saved.host;
      _port.text = '${saved.port}';
      _path.text = saved.path == '/' ? '' : saved.path;
    }
  }

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    _path.dispose();
    super.dispose();
  }

  void _save() {
    final String host = _host.text.trim();
    final int? port = int.tryParse(_port.text.trim());
    setState(() {
      _hostError = host.isEmpty
          ? 'Adres gerekli.'
          : (buildRobotEndpoint(host: host, port: '1', path: '') == null
              ? 'Geçersiz adres (IP ya da ad, boşluksuz).'
              : null);
      _portError = (port == null || port < 1 || port > 65535)
          ? 'Port 1–65535 arasında bir sayı olmalı.'
          : null;
      _pathError =
          _path.text.trim().contains(' ') ? 'Yol boşluk içeremez.' : null;
    });
    if (_hostError != null || _portError != null || _pathError != null) {
      return;
    }
    final Uri? endpoint = buildRobotEndpoint(
        host: _host.text, port: _port.text, path: _path.text, scheme: _scheme);
    if (endpoint != null && widget.controller.setAddress(endpoint.toString())) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Bağlantı ayarları')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            Text(
              'Robotun bağlantı bilgilerini robot ekibinden alın. '
              'Uygulamada varsayılan değer yoktur.',
              style: text.bodyLarge,
            ),
            const SizedBox(height: 24),
            TextField(
              key: const Key('hostField'),
              controller: _host,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: 'Adres (IP ya da ad)',
                errorText: _hostError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('portField'),
              controller: _port,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Port',
                errorText: _portError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('pathField'),
              controller: _path,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: 'Yol (isteğe bağlı)',
                helperText: 'Boş bırakılırsa kök (/) kullanılır.',
                errorText: _pathError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              key: const Key('saveButton'),
              onPressed: _save,
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/robot_config.dart';
import '../../data/robot/robot_scanner.dart';
import '../connection/robot_link_controller.dart';

/// Bağlantı ayarları (MD-18, ADR-016): the robot is found by a Bluetooth
/// LE scan for its service and picked from the list. Nothing is
/// pre-selected (ADR-008).
class ConnectionSettingsScreen extends StatefulWidget {
  const ConnectionSettingsScreen({
    super.key,
    required this.controller,
    this.scanner = const BleRobotScanner(),
  });

  final RobotLinkController controller;
  final RobotScanner scanner;

  @override
  State<ConnectionSettingsScreen> createState() =>
      _ConnectionSettingsScreenState();
}

class _ConnectionSettingsScreenState extends State<ConnectionSettingsScreen> {
  String? _deviceId;
  String? _deviceName;

  /// Devices seen in the last scan, by id.
  final Map<String, ScannedRobot> _found = <String, ScannedRobot>{};
  StreamSubscription<ScannedRobot>? _scan;
  bool _scanning = false;
  bool _scanned = false;
  bool _showAll = false;
  String? _scanError;
  String? _deviceError;

  @override
  void initState() {
    super.initState();
    final Uri? saved = parseRobotAddress(widget.controller.addressText);
    final BleTarget? t = saved == null ? null : BleTarget.fromUri(saved);
    if (t != null) {
      _deviceId = t.deviceId;
      _deviceName = t.deviceName;
    }
  }

  @override
  void dispose() {
    unawaited(_scan?.cancel());
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _scanError = null;
      _found.clear();
    });
    final String? problem = await widget.scanner.prepare();
    if (!mounted) {
      return;
    }
    if (problem != null) {
      setState(() => _scanError = problem);
      return;
    }
    await _scan?.cancel();
    setState(() {
      _scanning = true;
      _scanned = true;
    });
    _scan = widget.scanner.scan(onlyRobots: !_showAll).listen(
      (ScannedRobot r) {
        if (mounted) {
          setState(() => _found[r.id] = r);
        }
      },
      onError: (Object _) {
        if (mounted) {
          setState(() {
            _scanError = 'Tarama başlatılamadı. Bluetooth açık mı?';
            _scanning = false;
          });
        }
      },
      onDone: () {
        if (mounted) {
          setState(() => _scanning = false);
        }
      },
    );
  }

  Future<void> _stopScan() async {
    await _scan?.cancel();
    _scan = null;
    if (mounted) {
      setState(() => _scanning = false);
    }
  }

  /// Named devices first, then by signal strength.
  List<ScannedRobot> get _sorted {
    int rank(ScannedRobot r) => r.name != null && r.name!.isNotEmpty ? 0 : 1;
    return _found.values.toList()
      ..sort((ScannedRobot a, ScannedRobot b) {
        final int byRank = rank(a).compareTo(rank(b));
        return byRank != 0
            ? byRank
            : (b.rssi ?? -999).compareTo(a.rssi ?? -999);
      });
  }

  void _select(ScannedRobot r) {
    setState(() {
      _deviceId = r.id;
      _deviceName = r.name;
      _deviceError = null;
    });
    unawaited(_stopScan());
  }

  void _save() {
    if (_deviceId == null) {
      setState(() => _deviceError = 'Robotu tarayıp listeden seçin.');
      return;
    }
    final BleTarget target =
        BleTarget(deviceId: _deviceId!, deviceName: _deviceName);
    if (widget.controller.setAddress(target.toUri().toString())) {
      Navigator.of(context).pop();
    }
  }

  void _useDemo() {
    if (widget.controller.setAddress(demoRobotAddress.toString())) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<ScannedRobot> devices = _sorted;
    return Scaffold(
      appBar: AppBar(title: const Text('Bağlantı ayarları')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            Text(
              'Robot Bluetooth (BLE) ile bulunur. Robotu açın, telefonu '
              'yakınına getirin ve taramayı başlatın.',
              style: text.bodyLarge,
            ),
            const SizedBox(height: 24),
            Text('Seçili robot', style: text.titleMedium),
            const SizedBox(height: 8),
            Text(
              _deviceId == null
                  ? 'Seçilmedi'
                  : '${_deviceName ?? 'Adsız cihaz'} · $_deviceId',
              key: const Key('selectedDevice'),
              style: text.bodyLarge,
            ),
            if (_deviceError != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_deviceError!,
                    key: const Key('deviceError'),
                    style: text.bodyMedium?.copyWith(color: colors.error)),
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('scanButton'),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48)),
              onPressed: _scanning ? _stopScan : _startScan,
              icon: Icon(_scanning ? Icons.stop : Icons.bluetooth_searching),
              label: Text(_scanning ? 'Taramayı durdur' : 'Robotu tara'),
            ),
            CheckboxListTile(
              key: const Key('showAllDevices'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Tüm Bluetooth cihazlarını göster'),
              subtitle: const Text(
                  'Robot listede çıkmazsa açın (robot servisini yayınlamıyor '
                  'olabilir).'),
              value: _showAll,
              onChanged: _scanning
                  ? null
                  : (bool? v) => setState(() => _showAll = v ?? false),
            ),
            if (_scanning) const LinearProgressIndicator(),
            if (_scanError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_scanError!,
                    key: const Key('scanError'),
                    style: text.bodyMedium?.copyWith(color: colors.error)),
              ),
            for (final ScannedRobot r in devices)
              ListTile(
                key: Key('device-${r.id}'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.bluetooth),
                title: Text(r.name == null || r.name!.isEmpty
                    ? 'Adsız cihaz'
                    : r.name!),
                subtitle:
                    Text(r.rssi == null ? r.id : '${r.id} · ${r.rssi} dBm'),
                trailing: r.id == _deviceId
                    ? Icon(Icons.check, color: colors.primary)
                    : null,
                onTap: () => _select(r),
              ),
            if (_scanned && !_scanning && _found.isEmpty && _scanError == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Robot bulunamadı. Robot açık ve yakında mı?',
                  key: const Key('noDevices'),
                  style: text.bodyMedium,
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('saveButton'),
              onPressed: _save,
              child: const Text('Kaydet'),
            ),
            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 16),
            Text(
              'Robot yokken uygulamanın tamamını denemek için uygulama içi '
              'demo robotu kullanılabilir.',
              style: text.bodyMedium,
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('demoButton'),
              onPressed: _useDemo,
              child: const Text('Demo robotu kullan'),
            ),
          ],
        ),
      ),
    );
  }
}

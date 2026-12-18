import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/robot_config.dart';
import '../../core/theme/app_colors.dart';
import '../../data/camera/camera_service.dart';
import '../../data/robot/robot_scanner.dart';
import '../../demo/demo_camera.dart';
import '../../domain/link/link_monitor.dart';
import '../dashboard/dashboard_screen.dart';
import '../settings/connection_settings_screen.dart';
import 'robot_link_controller.dart';

/// S1 Bağlantı (docs/design/screens/s1-connection.md, MD-3, MD-17).
/// The endpoint is entered on the connection settings screen.
class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen(
      {super.key,
      required this.controller,
      this.camera,
      this.demo,
      this.scanner = const BleRobotScanner()});

  final RobotLinkController controller;

  /// Passed on to S2 (MD-6).
  final CameraService? camera;

  /// Demo robot and camera; used when the saved address is `demo`
  /// (ADR-015).
  final DemoKit? demo;

  /// Bluetooth scan used by the settings screen.
  final RobotScanner scanner;

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  RobotLinkController get _link => widget.controller;

  void _openDashboard() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (BuildContext context) {
        final DemoKit? demo =
            DemoKit.isDemo(_link.address) ? widget.demo : null;
        return DashboardScreen(
          controller: _link,
          camera: demo?.camera ?? widget.camera,
          analyzerFactory: demo?.analyzerFactory,
          demo: demo?.world,
        );
      },
    ));
  }

  void _openSettings() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (BuildContext context) =>
          ConnectionSettingsScreen(controller: _link, scanner: widget.scanner),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _link,
          builder: (BuildContext context, Widget? _) {
            final LinkStatus status = _link.status;
            // "Devam" only with a healthy link (s1-connection.md).
            final bool usable = status == LinkStatus.connected;
            final bool hasEndpoint = _link.hasEndpoint;
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) =>
                  SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  'CDTP Değerlendirme',
                                  style: text.labelLarge?.copyWith(
                                      color: colors.onSurfaceVariant),
                                ),
                              ),
                              IconButton(
                                key: const Key('settingsButton'),
                                tooltip: 'Bağlantı ayarları',
                                icon: const Icon(Icons.settings),
                                onPressed:
                                    _link.isActive ? null : _openSettings,
                              ),
                            ],
                          ),
                          Text('Robota Bağlan', style: text.titleLarge),
                          const SizedBox(height: 24),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Icon(Icons.bluetooth, color: colors.primary),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text('Robot (Bluetooth)',
                                            style: text.labelLarge?.copyWith(
                                                color:
                                                    colors.onSurfaceVariant)),
                                        const SizedBox(height: 4),
                                        Text(
                                          hasEndpoint
                                              ? describeRobotAddress(
                                                  _link.addressText)
                                              : 'Henüz seçilmedi. Robotu '
                                                  'Ayarlar’dan tarayıp seçin.',
                                          key: const Key('endpointText'),
                                          style: text.bodyLarge,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_link.errorText != null) ...<Widget>[
                            const SizedBox(height: 12),
                            Text(
                              _link.errorText!,
                              key: const Key('errorText'),
                              style: text.bodyLarge
                                  ?.copyWith(color: colors.error),
                            ),
                          ],
                          const SizedBox(height: 24),
                          if (status != LinkStatus.disconnected)
                            _StatusCard(controller: _link),
                          const Spacer(),
                          if (!hasEndpoint)
                            OutlinedButton(
                              key: const Key('openSettingsButton'),
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48)),
                              onPressed: _openSettings,
                              child: const Text('Bağlantı ayarlarını gir'),
                            ),
                          if (_link.isActive)
                            TextButton(
                              onPressed: _link.disconnect,
                              child: const Text('Bağlantıyı kes'),
                            ),
                          const SizedBox(height: 8),
                          FilledButton(
                            key: const Key('primaryButton'),
                            onPressed: !_link.isActive
                                ? (hasEndpoint
                                    ? () => _link.connect(_link.addressText)
                                    : null)
                                : usable
                                    ? _openDashboard
                                    : null,
                            child: Text(!_link.isActive
                                ? 'Bağlan'
                                : usable
                                    ? 'Devam'
                                    : 'Bağlanıyor…'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Status, robot identity, rate and missing messages.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.controller});

  final RobotLinkController controller;

  @override
  Widget build(BuildContext context) {
    final StatusColors status = Theme.of(context).extension<StatusColors>()!;
    final TextTheme text = Theme.of(context).textTheme;
    final LinkStatusView view = LinkStatusView.of(controller.status, status);
    final double? hz = controller.rateHz;

    return Container(
      key: const Key('statusCard'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: view.color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(view.icon, color: view.color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  view.label,
                  key: const Key('statusLabel'),
                  style: text.titleLarge?.copyWith(color: view.color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: <Widget>[
              _Fact(label: 'Robot', value: controller.hello?.robotId ?? '—'),
              _Fact(label: 'Firmware', value: controller.hello?.firmware ?? '—'),
              _Fact(
                label: 'Veri sıklığı',
                value: hz == null ? '—' : '${formatDecimal(hz, 1)} Hz',
                valueKey: const Key('rateValue'),
              ),
              _Fact(
                label: 'Kayıp mesaj',
                value: '${controller.monitor.lostCount}',
                valueKey: const Key('lostValue'),
              ),
              if (controller.monitor.malformedCount > 0)
                _Fact(
                  label: 'Bozuk mesaj',
                  value: '${controller.monitor.malformedCount}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, this.valueKey});

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label,
            style: text.labelLarge
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        Text(value,
            key: valueKey,
            style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

/// Label, icon and colour for a [LinkStatus]; never colour alone (tokens.md).
class LinkStatusView {
  const LinkStatusView(this.label, this.icon, this.color);

  factory LinkStatusView.of(LinkStatus status, StatusColors colors) {
    switch (status) {
      case LinkStatus.connected:
        return LinkStatusView('Bağlı', Icons.check_circle, colors.success);
      case LinkStatus.weak:
        return LinkStatusView(
            'Zayıf – veri gecikiyor', Icons.warning_amber, colors.warning);
      case LinkStatus.lost:
        return LinkStatusView('Koptu', Icons.link_off, colors.danger);
      case LinkStatus.connecting:
        return LinkStatusView('Bağlanıyor…', Icons.sync, colors.muted);
      case LinkStatus.disconnected:
        return LinkStatusView('Bağlı değil', Icons.portable_wifi_off, colors.muted);
    }
  }

  final String label;
  final IconData icon;
  final Color color;
}

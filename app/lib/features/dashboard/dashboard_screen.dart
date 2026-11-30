import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/link/link_monitor.dart';
import '../connection/connection_screen.dart';
import '../connection/robot_link_controller.dart';
import 'live_panel_state.dart';
import 'live_status_card.dart';

/// S2 Ana Panel (docs/design/screens/s2-dashboard.md).
/// MD-4: link badge and live battery / tilt card. Task selection,
/// calibration and "Testi Başlat" come with MD-5 / MD-7.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.controller});

  final RobotLinkController controller;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final TextTheme text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ana Panel')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (BuildContext context, Widget? _) {
            final LinkStatusView view =
                LinkStatusView.of(controller.status, colors);
            final double? hz = controller.rateHz;
            final LivePanelState live = LivePanelState.from(
              controller.lastTelemetry,
              controller.monitor.lastTelemetryAt,
              controller.now,
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: <Widget>[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    key: const Key('linkBadge'),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: view.color),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(view.icon, color: view.color, size: 18),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            (hz == null ||
                                    controller.status != LinkStatus.connected)
                                ? view.label
                                : '${view.label} · ${formatDecimal(hz, 1)} Hz',
                            style: TextStyle(
                                color: view.color, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                LiveStatusCard(state: live),
                const SizedBox(height: 24),
                Text(
                  'Görev seçimi ve "Testi Başlat" bir sonraki sürümde (MD-5) '
                  'bu ekrana gelecek.',
                  style: text.bodyLarge,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

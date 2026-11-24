import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../connection/connection_screen.dart';
import '../connection/robot_link_controller.dart';

/// S2 Ana Panel – placeholder until MD-4/MD-5 build it
/// (docs/design/screens/s2-dashboard.md). Shows the link badge so the
/// connection can be followed after leaving S1.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.controller});

  final RobotLinkController controller;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    return Scaffold(
      appBar: AppBar(title: const Text('Ana Panel')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ListenableBuilder(
            listenable: controller,
            builder: (BuildContext context, Widget? _) {
              final LinkStatusView view =
                  LinkStatusView.of(controller.status, colors);
              final double? hz = controller.rateHz;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(view.icon, color: view.color),
                      const SizedBox(width: 8),
                      Text(
                        hz == null
                            ? view.label
                            : '${view.label} · ${formatDecimal(hz, 1)} Hz',
                        style: TextStyle(
                            color: view.color, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Canlı pil ve eğim paneli ile görev seçimi bir sonraki '
                    'sürümde (MD-4, MD-5) bu ekrana gelecek.',
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/spec_config.dart';
import '../../core/theme/app_colors.dart';
import 'live_panel_state.dart';
import 'tilt_gauge.dart';

/// Live battery / charging / tilt card on S2 (MD-4, s2-dashboard.md item 2).
/// Large figures so they can be read from about 1.5 m away.
class LiveStatusCard extends StatelessWidget {
  const LiveStatusCard({super.key, required this.state});

  final LivePanelState state;

  /// Size of the battery and tilt figures (token "metric", 36 sp).
  static const double metricFontSize = 36;

  @override
  Widget build(BuildContext context) {
    final StatusColors status = Theme.of(context).extension<StatusColors>()!;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final Color valueColor = state.stale ? status.muted : colors.onSurface;
    final TextStyle metric = TextStyle(
      fontSize: metricFontSize,
      fontWeight: FontWeight.w600, // token "metric"
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      color: valueColor,
    );
    final TextStyle label =
        text.labelLarge!.copyWith(color: colors.onSurfaceVariant);

    Widget tile({required List<Widget> children}) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        );

    final Color tiltColor = state.stale
        ? status.muted
        : state.tiltWarning
            ? status.warning
            : colors.onSurface;

    return Column(
      key: const Key('liveStatusCard'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (state.stale)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: <Widget>[
                Icon(Icons.portable_wifi_off, color: status.muted, size: 18),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                      !state.hasData
                          ? 'Veri bekleniyor'
                          : 'Bağlantı yok – son bilinen değerler',
                      key: const Key('staleLabel'),
                      style: label.copyWith(color: status.muted)),
                ),
              ],
            ),
          ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              tile(children: <Widget>[
                Text('Pil', style: label),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(state.batteryText,
                      key: const Key('batteryValue'), style: metric),
                ),
                const SizedBox(height: 4),
                if (state.hasData && !state.chargingMeasured)
                  Text('Şarj: ölçülmüyor',
                      key: const Key('chargingNotMeasured'), style: label),
                if (state.charging)
                  Row(
                    key: const Key('chargingIndicator'),
                    children: <Widget>[
                      Icon(Icons.bolt, color: status.success, size: 20),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text('Şarj oluyor',
                            style: label.copyWith(
                                color: status.success,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
              ]),
              const SizedBox(width: 12),
              tile(children: <Widget>[
                Text('Eğim', style: label),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(state.tiltText,
                      key: const Key('tiltValue'),
                      style: metric.copyWith(color: tiltColor)),
                ),
                const SizedBox(height: 4),
                TiltGauge(
                  key: const Key('tiltGauge'),
                  tiltDeg: state.tiltDeg,
                  needleColor: tiltColor,
                  trackColor: colors.outlineVariant,
                  // Full token colour: ≥ 3:1 against the card (graphics).
                  zoneColor: status.success,
                  warningDeg: SpecConfig.tiltWarningDeg,
                ),
                if (state.tiltWarning)
                  Row(
                    key: const Key('tiltWarning'),
                    children: <Widget>[
                      Icon(Icons.warning_amber, color: status.warning, size: 18),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                            '${_degrees(SpecConfig.tiltWarningDeg)}° üzeri',
                            style: label.copyWith(color: status.warning)),
                      ),
                    ],
                  ),
              ]),
            ],
          ),
        ),
        if (state.gloveText != null || state.gloveLinkText != null) ...<Widget>[
          const SizedBox(height: 12),
          tile(children: <Widget>[
            Text('Eldiven', style: label),
            const SizedBox(height: 4),
            if (state.gloveText != null)
              Text(state.gloveText!,
                  key: const Key('gloveCommand'),
                  style: Theme.of(context).textTheme.titleMedium),
            if (state.gloveLinkText != null)
              Row(
                key: const Key('gloveLink'),
                children: <Widget>[
                  Icon(
                    state.gloveLinkLost ? Icons.link_off : Icons.link,
                    size: 18,
                    color: state.gloveLinkLost ? status.warning : status.success,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text('Eldiven–robot: ${state.gloveLinkText}',
                        style: label.copyWith(
                            color: state.gloveLinkLost
                                ? status.warning
                                : null)),
                  ),
                ],
              ),
          ]),
        ],
      ],
    );
  }
}

/// "10" for 10.0, "7,5" for 7.5.
String _degrees(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString().replaceAll('.', ',');

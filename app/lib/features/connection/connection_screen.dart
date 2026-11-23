import 'package:material_ui/material_ui.dart';

/// S1 Bağlantı – placeholder until MD-3 implements the WebSocket link.
///
/// Layout follows docs/design/screens/s1-connection.md; the connect button
/// is disabled because there is no robot client yet.
class ConnectionScreen extends StatelessWidget {
  const ConnectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'CDTP Değerlendirme',
                style: text.labelLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text('Robota Bağlan', style: text.titleLarge),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(Icons.wifi, color: colors.primary),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Telefonu robotun Wi-Fi ağına (CDTP-ROBOT-…) bağlayın, '
                          'ardından adresi kontrol edip bağlanın.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              const FilledButton(
                onPressed: null,
                child: Text('Bağlan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

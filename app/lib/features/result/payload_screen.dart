import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/evaluation/eval_input.dart';

/// S5 Kutu Durumu (docs/design/screens/s5-payload.md): only when the box
/// marker was out of view for more than 2 s. The choice is required, then
/// confirmed; it is written as a user declaration. Pops with the answer.
class PayloadScreen extends StatefulWidget {
  const PayloadScreen({super.key});

  @override
  State<PayloadScreen> createState() => _PayloadScreenState();
}

class _PayloadScreenState extends State<PayloadScreen> {
  PayloadDeclaration? _chosen;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final TextTheme text = Theme.of(context).textTheme;
    Widget card(PayloadDeclaration d, String label, IconData icon, Color c) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: OutlinedButton.icon(
            key: Key('payload-${d.name}'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(120),
              side: BorderSide(color: c, width: 2),
            ),
            onPressed: () => setState(() => _chosen = d),
            icon: Icon(icon, color: c, size: 32),
            label: Text(label, style: text.titleLarge),
          ),
        );
    final PayloadDeclaration? chosen = _chosen;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
            title: const Text('Kutu durumu'), automaticallyImplyLeading: false),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              Text('Kutu etiketi görünmedi. İlaç kutusu robotun üzerinde mi?',
                  style: text.titleLarge),
              const SizedBox(height: 8),
              const Text('Bu seçim raporda kullanıcı beyanı olarak yer alır '
                  've sonradan değiştirilemez.'),
              const SizedBox(height: 20),
              if (chosen == null) ...<Widget>[
                card(PayloadDeclaration.onBoard, 'Kutu robotta',
                    Icons.check_circle, colors.success),
                card(PayloadDeclaration.dropped, 'Kutu düştü', Icons.cancel,
                    colors.danger),
              ] else ...<Widget>[
                Text(
                  '${chosen == PayloadDeclaration.onBoard ? 'Kutu robotta' : 'Kutu düştü'} '
                  'olarak kaydedilecek. Onaylıyor musunuz?',
                  key: const Key('payloadConfirmText'),
                  style: text.titleLarge,
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('payloadBack'),
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(56)),
                        onPressed: () => setState(() => _chosen = null),
                        child: const Text('Geri'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const Key('payloadConfirm'),
                        onPressed: () => Navigator.of(context).pop(chosen),
                        child: const Text('Onayla'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

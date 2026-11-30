import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/camera/camera_service.dart';
import '../../domain/calibration/calibration.dart';
import '../../domain/vision/motion_tracker.dart';
import 'calibration_controller.dart';

/// S3 Kalibrasyon (docs/design/screens/s3-calibration.md, MD-7). Pops with
/// the saved [Calibration], or null when left without saving.
class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key, required this.controller});

  /// Owned by the screen: started on open, disposed on close.
  final CalibrationController controller;

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  CalibrationController get c => widget.controller;
  late final TextEditingController _size = TextEditingController(
      text: (c.markerSizeM * 100).toStringAsFixed(1).replaceAll('.', ','));
  String? _sizeError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(c.start());
  }

  @override
  void dispose() {
    _size.dispose();
    c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final Calibration saved = await c.save();
    if (mounted) {
      Navigator.of(context).pop(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final TextTheme text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Kalibrasyon')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: c,
          builder: (BuildContext context, Widget? _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    children: <Widget>[
                      _StepIndicator(step: c.step),
                      const SizedBox(height: 12),
                      _Preview(camera: c.camera, colors: colors),
                      const SizedBox(height: 16),
                      if (c.error != null)
                        Text(c.error!,
                            key: const Key('calibrationError'),
                            style: TextStyle(color: colors.danger)),
                      ..._stepBody(text, colors),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: <Widget>[
                      if (c.step.index > 0)
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('calibrationBack'),
                            style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(56)),
                            onPressed: c.back,
                            child: const Text('Geri'),
                          ),
                        ),
                      if (c.step.index > 0) const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: c.step == CalibrationStep.verify
                            ? FilledButton(
                                key: const Key('calibrationSave'),
                                onPressed: _saving ? null : _save,
                                child: const Text('Kaydet'),
                              )
                            : FilledButton(
                                key: const Key('calibrationNext'),
                                onPressed: c.canGoNext ? c.next : null,
                                child: Text(c.step == CalibrationStep.station &&
                                        !c.hasStationPoint
                                    ? 'Atla'
                                    : 'İleri'),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _stepBody(TextTheme text, StatusColors colors) {
    Widget status(bool ok, String yes, String no, String key) => Row(
          key: Key(key),
          children: <Widget>[
            Icon(ok ? Icons.check_circle : Icons.search,
                color: ok ? colors.success : colors.warning),
            const SizedBox(width: 8),
            Expanded(child: Text(ok ? yes : no)),
          ],
        );
    switch (c.step) {
      case CalibrationStep.place:
        return <Widget>[
          Text('1. Telefonu yerleştir', style: text.titleLarge),
          const SizedBox(height: 8),
          const Text('Telefonu sabitleyin; robotun tüm hareket alanı görünsün.'),
          const SizedBox(height: 12),
          status(c.robotSeen, 'İşaretçi bulundu ✓',
              'Robot üzerindeki işaretçiyi göremiyorum', 'robotMarkerStatus'),
          const SizedBox(height: 8),
          Text(
            'Görüş açısı: ${c.horizontalFovDeg.round()}° '
            '(${c.fovFromDevice ? 'telefonun lens bilgisinden' : 'varsayılan'})',
            key: const Key('fovText'),
            style: TextStyle(color: colors.muted),
          ),
        ];
      case CalibrationStep.size:
        return <Widget>[
          Text('2. İşaretçi boyutu', style: text.titleLarge),
          const SizedBox(height: 12),
          TextField(
            key: const Key('markerSizeField'),
            controller: _size,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Kenar uzunluğu',
              suffixText: 'cm',
              helperText: 'Etiketin bir kenarını cetvelle ölçün.',
              errorText: _sizeError,
              border: const OutlineInputBorder(),
            ),
            onChanged: (String v) => setState(() {
              _sizeError = c.setMarkerSizeText(v)
                  ? null
                  : '${(CalibrationLimits.minMarkerSizeM * 100).round()}–'
                      '${(CalibrationLimits.maxMarkerSizeM * 100).round()} cm '
                      'arası bir sayı girin';
            }),
          ),
          const SizedBox(height: 16),
          Text('İşaretçi robotun hangi yüzünde?', style: text.labelLarge),
          const SizedBox(height: 6),
          SegmentedButton<MarkerFace>(
            key: const Key('faceSelector'),
            showSelectedIcon: false,
            segments: const <ButtonSegment<MarkerFace>>[
              ButtonSegment<MarkerFace>(value: MarkerFace.front, label: Text('Ön')),
              ButtonSegment<MarkerFace>(value: MarkerFace.back, label: Text('Arka')),
              ButtonSegment<MarkerFace>(value: MarkerFace.left, label: Text('Sol')),
              ButtonSegment<MarkerFace>(value: MarkerFace.right, label: Text('Sağ')),
            ],
            selected: <MarkerFace>{c.face},
            onSelectionChanged: (Set<MarkerFace> s) => c.setFace(s.first),
          ),
          const SizedBox(height: 6),
          Text('İleri/Geri yönü buna göre hesaplanır.',
              style: TextStyle(color: colors.muted)),
        ];
      case CalibrationStep.station:
        return <Widget>[
          Text('3. İstasyon', style: text.titleLarge),
          const SizedBox(height: 8),
          status(c.stationSeen, 'İstasyon işaretçisi bulundu ✓',
              'İstasyon işaretçisini (ID 1) göremiyorum', 'stationMarkerStatus'),
          const SizedBox(height: 8),
          const Text('Robotu istasyona yerleştirin, sonra kaydedin.'),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('recordStationButton'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: c.robotSeen && c.stationSeen ? c.recordStation : null,
            child: const Text('İstasyon noktasını kaydet'),
          ),
          if (c.hasStationPoint)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('İstasyon noktası kaydedildi ✓',
                  key: const Key('stationRecorded'),
                  style: TextStyle(color: colors.success)),
            ),
          const SizedBox(height: 8),
          Text(
            'Şarj Etme ve Bütünleşik Görev için gerekli; Statik Denge ve '
            'Robot Yönlendirmesi için atlanabilir.',
            style: TextStyle(color: colors.muted),
          ),
        ];
      case CalibrationStep.verify:
        final double? m = c.measuredM;
        final bool ok = m != null && isVerificationOk(m);
        return <Widget>[
          Text('4. Doğrula (önerilir)', style: text.titleLarge),
          const SizedBox(height: 8),
          const Text('"Başlangıcı işaretle"ye basın, sonra robotu 1 m ileri '
              'itin ya da sürün.'),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('startVerifyButton'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: c.robotSeen ? c.startVerify : null,
            child: Text(c.verifyStarted ? 'Tekrar dene' : 'Başlangıcı işaretle'),
          ),
          if (m != null && c.verifyStarted)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Ölçülen: ${formatMeasured(m)}',
                key: const Key('measuredText'),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: ok ? colors.success : colors.warning,
                ),
              ),
            ),
        ];
    }
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});

  final CalibrationStep step;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Adım ${step.index + 1} / ${CalibrationStep.values.length}',
      excludeSemantics: true,
      child: Row(
        key: const Key('stepIndicator'),
        children: <Widget>[
          for (final CalibrationStep s in CalibrationStep.values) ...<Widget>[
            CircleAvatar(
              radius: 14,
              backgroundColor: s.index <= step.index
                  ? scheme.primary
                  : scheme.surfaceContainerHighest,
              child: Text('${s.index + 1}',
                  style: TextStyle(
                      color: s.index <= step.index
                          ? scheme.onPrimary
                          : scheme.onSurfaceVariant)),
            ),
            if (s.index < CalibrationStep.values.length - 1)
              Expanded(
                child: Divider(
                    color: s.index < step.index
                        ? scheme.primary
                        : scheme.surfaceContainerHighest),
              ),
          ],
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.camera, required this.colors});

  final CameraService camera;
  final StatusColors colors;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 220,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        alignment: Alignment.center,
        child: ListenableBuilder(
          listenable: camera,
          builder: (BuildContext context, Widget? _) {
            final Widget? p = camera.buildPreview();
            return p ??
                Text('Kamera önizlemesi yok',
                    style: TextStyle(color: colors.muted));
          },
        ),
      ),
    );
  }
}

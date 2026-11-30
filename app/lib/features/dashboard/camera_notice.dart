import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/camera_config.dart';
import '../../core/theme/app_colors.dart';
import '../../data/camera/camera_service.dart';

/// Camera problem card on S2 (MD-6 criterion 1): permission refused →
/// explanation + "Ayarları aç"; camera failed → "Tekrar dene". Nothing is
/// shown while the camera is fine or opening.
class CameraNotice extends StatelessWidget {
  const CameraNotice({
    super.key,
    required this.camera,
    required this.onOpenSettings,
  });

  final CameraService camera;
  final Future<void> Function() onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: camera,
      builder: (BuildContext context, Widget? _) {
        final CameraStatus status = camera.status;
        final StatusColors colors =
            Theme.of(context).extension<StatusColors>()!;
        final Size? size = camera.videoSize;
        if (status == CameraStatus.ready &&
            size != null &&
            size.shortestSide < CameraConfig.minVideoHeight) {
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Semantics(
              liveRegion: true,
              child: Text(
                'Kamera ${size.shortestSide.round()}p veriyor; en az '
                '${CameraConfig.minVideoHeight}p önerilir. Ölçüm daha az '
                'kesin olabilir.',
                key: const Key('lowResolutionNotice'),
                style: TextStyle(color: colors.warning),
              ),
            ),
          );
        }
        if (status != CameraStatus.denied && status != CameraStatus.failed) {
          return const SizedBox.shrink();
        }
        final bool denied = status == CameraStatus.denied;
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Semantics(
            liveRegion: true,
            child: Card(
            key: const Key('cameraNotice'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(Icons.no_photography, color: colors.warning),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          denied ? 'Kamera izni gerekli' : 'Kamera açılamadı',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    camera.errorText ??
                        (denied
                            ? 'Test videosu ve ölçümler için kameraya izin '
                                'verin.'
                            : 'Kamera şu an kullanılamıyor.'),
                    key: const Key('cameraNoticeText'),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      OutlinedButton(
                        key: const Key('cameraNoticeAction'),
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48)),
                        onPressed: denied
                            ? () => unawaited(onOpenSettings())
                            : () => unawaited(camera.open()),
                        child: Text(denied ? 'Ayarları aç' : 'Tekrar dene'),
                      ),
                      if (denied)
                        TextButton(
                          key: const Key('cameraNoticeRetry'),
                          style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48)),
                          onPressed: () => unawaited(camera.open()),
                          child: const Text('Tekrar dene'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          ),
        );
      },
    );
  }
}

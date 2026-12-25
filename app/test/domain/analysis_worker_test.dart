import 'package:cdtp_app/domain/vision/analysis_worker.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/marker_render.dart';
import '../support/marker_sizes.dart';

void main() {
  final CameraIntrinsics k =
      CameraIntrinsics.fromFov(width: 640, height: 360, horizontalFovDeg: 60);

  test('analyses frames in a background isolate; busy frames are dropped',
      () async {
    final AnalysisWorker w = await AnalysisWorker.start(intrinsics: k, sizes: tenCmSizes);
    final GrayImage img = renderScene(640, 360, k,
        const <SceneMarker>[SceneMarker(0, 0.10, Vec3(0.1, 0, 1.4))]);
    final Future<FrameObservation?> first = w.analyze(img)!;
    expect(w.isBusy, isTrue);
    expect(w.analyze(img), isNull, reason: 'one frame in flight at a time');
    final FrameObservation? obs = await first;
    expect(obs, isNotNull);
    final MarkerPose p = obs![0]!;
    expect((p.translation - const Vec3(0.1, 0, 1.4)).length, lessThan(0.02));
    expect(w.isBusy, isFalse);
    // A strided image is packed correctly.
    final GrayImage wide = GrayImage(320, 360, img.data, stride: 640);
    final FrameObservation? left = await w.analyze(wide);
    expect(left, isNotNull);
    await w.close();
    expect(w.analyze(img), isNull);
  });

  test('a closed worker reports it and refuses frames', () async {
    final AnalysisWorker w = await AnalysisWorker.start(intrinsics: k, sizes: tenCmSizes);
    expect(w.isClosed, isFalse);
    await w.close();
    expect(w.isClosed, isTrue);
    expect(w.analyze(GrayImage.filled(64, 64, 100)), isNull);
  });
}

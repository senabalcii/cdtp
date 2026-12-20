import 'dart:typed_data';

import 'package:camera/camera.dart';

import '../../domain/vision/gray_image.dart';

/// Luminance of a camera frame (MD-8).
/// - YUV 4:2:0 / NV21 (Android): the Y plane is used as it is (no copy).
/// - BGRA 8888 (iOS): converted with the BT.601 luma weights.
/// Returns null for other formats.
GrayImage? grayFromCameraImage(CameraImage image) {
  if (image.planes.isEmpty) {
    return null;
  }
  final Plane first = image.planes.first;
  switch (image.format.group) {
    case ImageFormatGroup.yuv420:
    case ImageFormatGroup.nv21:
      return GrayImage(image.width, image.height, first.bytes,
          stride: first.bytesPerRow);
    case ImageFormatGroup.bgra8888:
      return grayFromBgra(
          first.bytes, image.width, image.height, first.bytesPerRow);
    default:
      return null;
  }
}

/// BGRA bytes ([rowBytes] per row) → gray, Y = 0.114 B + 0.587 G + 0.299 R.
GrayImage grayFromBgra(Uint8List bgra, int width, int height, int rowBytes) {
  final Uint8List out = Uint8List(width * height);
  for (int y = 0; y < height; y++) {
    int i = y * rowBytes;
    final int o = y * width;
    for (int x = 0; x < width; x++) {
      out[o + x] = (29 * bgra[i] + 150 * bgra[i + 1] + 77 * bgra[i + 2]) >> 8;
      i += 4;
    }
  }
  return GrayImage(width, height, out);
}

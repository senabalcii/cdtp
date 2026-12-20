import 'dart:typed_data';

/// 8-bit grayscale image, row-major. [stride] ≥ [width] lets the camera's
/// Y plane be used without copying.
class GrayImage {
  GrayImage(this.width, this.height, this.data, {int? stride})
      : stride = stride ?? width {
    if (height > 0 &&
        (this.stride < width ||
            data.length < (height - 1) * this.stride + width)) {
      throw ArgumentError('image data too small');
    }
  }

  /// A uniform image (tests).
  factory GrayImage.filled(int width, int height, int value) =>
      GrayImage(width, height, Uint8List(width * height)..fillRange(0, width * height, value));

  /// A view of the rectangle at ([x], [y]) of size [w]×[h], sharing the
  /// pixels (no copy). The rectangle is clipped to the image.
  GrayImage crop(int x, int y, int w, int h) {
    final int x0 = x.clamp(0, width);
    final int y0 = y.clamp(0, height);
    final int x1 = (x + w).clamp(0, width);
    final int y1 = (y + h).clamp(0, height);
    final int cw = x1 - x0;
    final int ch = y1 - y0;
    if (cw <= 0 || ch <= 0) {
      return GrayImage(0, 0, Uint8List(0));
    }
    final int start = y0 * stride + x0;
    final int end = (y1 - 1) * stride + x1;
    return GrayImage(cw, ch, Uint8List.sublistView(data, start, end),
        stride: stride);
  }

  final int width;
  final int height;
  final int stride;
  final Uint8List data;

  int at(int x, int y) => data[y * stride + x];

  /// Bilinear sample at sub-pixel position (pixel centres at integers), or
  /// null outside the image.
  double? sample(double x, double y) {
    final int x0 = x.floor();
    final int y0 = y.floor();
    if (x0 < 0 || y0 < 0 || x0 + 1 >= width || y0 + 1 >= height) {
      return null;
    }
    final double fx = x - x0;
    final double fy = y - y0;
    final int i = y0 * stride + x0;
    final int a = data[i];
    final int b = data[i + 1];
    final int c = data[i + stride];
    final int d = data[i + stride + 1];
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy;
  }
}

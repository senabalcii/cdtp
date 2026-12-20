import 'dart:math' as math;

/// Small linear-algebra helpers for the marker detector and pose (MD-8).
/// Pure Dart, doubles only.

/// 2-D point.
class Point2 {
  const Point2(this.x, this.y);

  final double x;
  final double y;

  Point2 operator +(Point2 o) => Point2(x + o.x, y + o.y);
  Point2 operator -(Point2 o) => Point2(x - o.x, y - o.y);
  Point2 operator *(double k) => Point2(x * k, y * k);

  double distanceTo(Point2 o) => math.sqrt((x - o.x) * (x - o.x) + (y - o.y) * (y - o.y));

  @override
  String toString() => '(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)})';
}

/// 3-D vector.
class Vec3 {
  const Vec3(this.x, this.y, this.z);

  static const Vec3 zero = Vec3(0, 0, 0);

  final double x;
  final double y;
  final double z;

  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);
  Vec3 operator *(double k) => Vec3(x * k, y * k, z * k);
  Vec3 operator -() => Vec3(-x, -y, -z);

  double dot(Vec3 o) => x * o.x + y * o.y + z * o.z;

  Vec3 cross(Vec3 o) =>
      Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double get length => math.sqrt(x * x + y * y + z * z);

  Vec3 normalized() {
    final double l = length;
    return l == 0 ? this : this * (1 / l);
  }

  @override
  String toString() =>
      '(${x.toStringAsFixed(4)}, ${y.toStringAsFixed(4)}, ${z.toStringAsFixed(4)})';
}

/// 3×3 matrix, row-major.
class Mat3 {
  const Mat3(this.m);

  /// Builds a matrix from its three columns.
  factory Mat3.columns(Vec3 c0, Vec3 c1, Vec3 c2) => Mat3(<double>[
        c0.x, c1.x, c2.x, //
        c0.y, c1.y, c2.y, //
        c0.z, c1.z, c2.z,
      ]);

  static const Mat3 identity = Mat3(<double>[1, 0, 0, 0, 1, 0, 0, 0, 1]);

  final List<double> m;

  double get(int r, int c) => m[r * 3 + c];

  Vec3 column(int c) => Vec3(m[c], m[3 + c], m[6 + c]);

  Vec3 operator *(Vec3 v) => Vec3(
        m[0] * v.x + m[1] * v.y + m[2] * v.z,
        m[3] * v.x + m[4] * v.y + m[5] * v.z,
        m[6] * v.x + m[7] * v.y + m[8] * v.z,
      );

  Mat3 mul(Mat3 o) {
    final List<double> r = List<double>.filled(9, 0);
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        double s = 0;
        for (int k = 0; k < 3; k++) {
          s += m[i * 3 + k] * o.m[k * 3 + j];
        }
        r[i * 3 + j] = s;
      }
    }
    return Mat3(r);
  }

  Mat3 transposed() => Mat3(<double>[
        m[0], m[3], m[6], //
        m[1], m[4], m[7], //
        m[2], m[5], m[8],
      ]);

  /// Rotation matrix for the rotation vector [w] (axis × angle, radians).
  static Mat3 rodrigues(Vec3 w) {
    final double th = w.length;
    if (th < 1e-12) {
      return identity;
    }
    final Vec3 k = w * (1 / th);
    final double s = math.sin(th);
    final double c = 1 - math.cos(th);
    final List<double> kx = <double>[0, -k.z, k.y, k.z, 0, -k.x, -k.y, k.x, 0];
    final Mat3 kxm = Mat3(kx);
    final Mat3 kx2 = kxm.mul(kxm);
    return Mat3(List<double>.generate(
        9, (int i) => identity.m[i] + s * kx[i] + c * kx2.m[i]));
  }
}

/// Solves the n×n system [a]·x = [b] in place (Gaussian elimination with
/// partial pivoting). Returns null when singular.
List<double>? solveLinear(List<List<double>> a, List<double> b) {
  final int n = b.length;
  for (int col = 0; col < n; col++) {
    int pivot = col;
    double best = a[col][col].abs();
    for (int r = col + 1; r < n; r++) {
      final double v = a[r][col].abs();
      if (v > best) {
        best = v;
        pivot = r;
      }
    }
    if (best < 1e-12) {
      return null;
    }
    if (pivot != col) {
      final List<double> t = a[pivot];
      a[pivot] = a[col];
      a[col] = t;
      final double tb = b[pivot];
      b[pivot] = b[col];
      b[col] = tb;
    }
    for (int r = col + 1; r < n; r++) {
      final double f = a[r][col] / a[col][col];
      if (f == 0) {
        continue;
      }
      for (int c = col; c < n; c++) {
        a[r][c] -= f * a[col][c];
      }
      b[r] -= f * b[col];
    }
  }
  final List<double> x = List<double>.filled(n, 0);
  for (int r = n - 1; r >= 0; r--) {
    double s = b[r];
    for (int c = r + 1; c < n; c++) {
      s -= a[r][c] * x[c];
    }
    x[r] = s / a[r][r];
  }
  return x;
}

/// Projective map from 4 source points to 4 destination points.
class Homography {
  const Homography(this.h);

  /// Row-major 3×3 with h[8] = 1.
  final List<double> h;

  /// Returns null for degenerate point sets.
  static Homography? fromPoints(List<Point2> src, List<Point2> dst) {
    final List<List<double>> a = <List<double>>[];
    final List<double> b = <double>[];
    for (int i = 0; i < 4; i++) {
      final double x = src[i].x;
      final double y = src[i].y;
      final double u = dst[i].x;
      final double v = dst[i].y;
      a.add(<double>[x, y, 1, 0, 0, 0, -u * x, -u * y]);
      b.add(u);
      a.add(<double>[0, 0, 0, x, y, 1, -v * x, -v * y]);
      b.add(v);
    }
    final List<double>? s = solveLinear(a, b);
    return s == null ? null : Homography(<double>[...s, 1]);
  }

  Point2 map(double x, double y) {
    final double w = h[6] * x + h[7] * y + h[8];
    return Point2((h[0] * x + h[1] * y + h[2]) / w, (h[3] * x + h[4] * y + h[5]) / w);
  }

  Vec3 column(int c) => Vec3(h[c], h[3 + c], h[6 + c]);
}

import 'dart:math' as math;
import 'dart:typed_data';

import 'aruco_dictionary.dart';
import 'geometry.dart';
import 'gray_image.dart';

/// One detected marker. [corners] are in the marker's own order: top-left,
/// top-right, bottom-right, bottom-left as printed (OpenCV ArUco order), in
/// image pixels with sub-pixel accuracy (pixel centres at integers).
class DetectedMarker {
  const DetectedMarker(this.id, this.corners);

  final int id;
  final List<Point2> corners;

  Point2 get center => Point2(
        (corners[0].x + corners[1].x + corners[2].x + corners[3].x) / 4,
        (corners[0].y + corners[1].y + corners[2].y + corners[3].y) / 4,
      );

  /// Mean side length in pixels.
  double get sidePx {
    double s = 0;
    for (int i = 0; i < 4; i++) {
      s += corners[i].distanceTo(corners[(i + 1) % 4]);
    }
    return s / 4;
  }
}

/// Tuning of [ArucoDetector]. Defaults suit 720p frames with a 10 cm
/// marker at 1–3 m.
class ArucoDetectorConfig {
  const ArucoDetectorConfig({
    this.thresholdRadius,
    this.thresholdOffset = 7,
    this.minSidePx = 12,
    this.maxSideFraction = 0.8,
    this.minContrast = 20,
  });

  /// Half window of the adaptive threshold; null = min(w, h) / 60, ≥ 5.
  final int? thresholdRadius;

  /// A pixel is dark when it is this much below its window mean.
  final int thresholdOffset;

  /// Smallest marker side considered, in pixels.
  final int minSidePx;

  /// Largest marker side as a fraction of the image size.
  final double maxSideFraction;

  /// Smallest dark/light difference inside a marker.
  final double minContrast;
}

/// Finds the `DICT_4X4_50` markers in a grey frame. Two implementations:
/// [ArucoDetector] (pure Dart, ADR-011) and the OpenCV one in
/// `lib/data/vision/` (ADR-017, under evaluation).
abstract interface class MarkerDetector {
  List<DetectedMarker> detect(GrayImage img);
}

/// ArUco `DICT_4X4_50` detector in pure Dart (ADR-011): adaptive threshold
/// → dark components → convex hull → quadrilateral → sub-pixel edges →
/// 6×6 cell decode → dictionary match.
class ArucoDetector implements MarkerDetector {
  const ArucoDetector([this.config = const ArucoDetectorConfig()]);

  final ArucoDetectorConfig config;

  @override
  List<DetectedMarker> detect(GrayImage img) {
    final int w = img.width;
    final int h = img.height;
    final int r = config.thresholdRadius ?? math.max(5, math.min(w, h) ~/ 60);
    final Uint8List dark = _threshold(img, r, config.thresholdOffset);
    final Int32List labels = Int32List(w * h);
    final List<_Component> comps = _components(dark, labels, w, h);
    final List<DetectedMarker> out = <DetectedMarker>[];
    final int minSide = config.minSidePx;
    for (final _Component c in comps) {
      final int cw = c.maxX - c.minX + 1;
      final int ch = c.maxY - c.minY + 1;
      if (cw < minSide || ch < minSide || c.count < 4 * minSide) {
        continue;
      }
      if (cw > w * config.maxSideFraction || ch > h * config.maxSideFraction) {
        continue;
      }
      final List<Point2> pts = <Point2>[];
      for (int y = c.minY; y <= c.maxY; y++) {
        int lo = -1;
        int hi = -1;
        final int row = y * w;
        for (int x = c.minX; x <= c.maxX; x++) {
          if (labels[row + x] == c.label) {
            if (lo < 0) {
              lo = x;
            }
            hi = x;
          }
        }
        if (lo >= 0) {
          // Pixel corners: the region covers [lo, hi + 1) × [y, y + 1).
          pts
            ..add(Point2(lo.toDouble(), y.toDouble()))
            ..add(Point2(hi + 1.0, y.toDouble()))
            ..add(Point2(lo.toDouble(), y + 1.0))
            ..add(Point2(hi + 1.0, y + 1.0));
        }
      }
      final List<Point2> hull = convexHull(pts);
      if (hull.length < 4) {
        continue;
      }
      final (List<Point2>, double)? quad = largestQuad(hull);
      final double hullArea = polygonArea(hull);
      // Small markers turned in plane have octagon-like pixel hulls: the
      // largest inner quadrilateral covers less of them (review MD-8 Z7).
      final double minRatio = math.sqrt(hullArea) < 30 ? 0.8 : 0.9;
      if (quad == null || quad.$2 < minRatio * hullArea) {
        continue;
      }
      // Pixel-corner coordinates → pixel-centre coordinates.
      List<Point2> q = quad.$1.map((Point2 p) => Point2(p.x - 0.5, p.y - 0.5)).toList();
      if (_signedArea(q) < 0) {
        q = q.reversed.toList();
      }
      final List<Point2> refined = _refine(img, q) ?? q;
      final int? bits = _decode(img, refined);
      if (bits == null) {
        continue;
      }
      final (int, int)? m = ArucoDict4x4.match(bits);
      if (m == null) {
        continue;
      }
      // The bits were read from refined[0]; after `rot` clockwise turns
      // they equal the code, so the printed top-left is refined[(4-rot)%4].
      final int k = (4 - m.$2) % 4;
      out.add(DetectedMarker(
          m.$1, <Point2>[...refined.sublist(k), ...refined.sublist(0, k)]));
    }
    return out;
  }

  // --- threshold ------------------------------------------------------------

  static Uint8List _threshold(GrayImage img, int r, int offset) {
    final int w = img.width;
    final int h = img.height;
    final int iw = w + 1;
    final Uint32List integral = Uint32List(iw * (h + 1));
    for (int y = 0; y < h; y++) {
      int rowSum = 0;
      final int src = y * img.stride;
      final int dst = (y + 1) * iw;
      for (int x = 0; x < w; x++) {
        rowSum += img.data[src + x];
        integral[dst + x + 1] = integral[dst - iw + x + 1] + rowSum;
      }
    }
    final Uint8List dark = Uint8List(w * h);
    for (int y = 0; y < h; y++) {
      final int y0 = math.max(0, y - r);
      final int y1 = math.min(h, y + r + 1);
      for (int x = 0; x < w; x++) {
        final int x0 = math.max(0, x - r);
        final int x1 = math.min(w, x + r + 1);
        final int n = (y1 - y0) * (x1 - x0);
        final int s = integral[y1 * iw + x1] -
            integral[y0 * iw + x1] -
            integral[y1 * iw + x0] +
            integral[y0 * iw + x0];
        if (img.data[y * img.stride + x] * n < s - offset * n) {
          dark[y * w + x] = 1;
        }
      }
    }
    return dark;
  }

  // --- connected components (4-neighbour) ----------------------------------

  static List<_Component> _components(
      Uint8List dark, Int32List labels, int w, int h) {
    final List<_Component> comps = <_Component>[];
    final Int32List queue = Int32List(w * h);
    int next = 0;
    for (int start = 0; start < w * h; start++) {
      if (dark[start] == 0 || labels[start] != 0) {
        continue;
      }
      next++;
      labels[start] = next;
      int head = 0;
      int tail = 0;
      queue[tail++] = start;
      final _Component c = _Component(next, start % w, start ~/ w);
      while (head < tail) {
        final int i = queue[head++];
        final int x = i % w;
        final int y = i ~/ w;
        c.add(x, y);
        if (x + 1 < w && dark[i + 1] != 0 && labels[i + 1] == 0) {
          labels[i + 1] = next;
          queue[tail++] = i + 1;
        }
        if (x > 0 && dark[i - 1] != 0 && labels[i - 1] == 0) {
          labels[i - 1] = next;
          queue[tail++] = i - 1;
        }
        if (y + 1 < h && dark[i + w] != 0 && labels[i + w] == 0) {
          labels[i + w] = next;
          queue[tail++] = i + w;
        }
        if (y > 0 && dark[i - w] != 0 && labels[i - w] == 0) {
          labels[i - w] = next;
          queue[tail++] = i - w;
        }
      }
      comps.add(c);
    }
    return comps;
  }

  // --- sub-pixel edges ---------------------------------------------------------

  /// Moves each edge to where the intensity crosses the dark/light midpoint
  /// along its normal, fits a line per edge and intersects them.
  static List<Point2>? _refine(GrayImage img, List<Point2> q) {
    final double cx = (q[0].x + q[1].x + q[2].x + q[3].x) / 4;
    final double cy = (q[0].y + q[1].y + q[2].y + q[3].y) / 4;
    final List<(Point2, Point2)> lines = <(Point2, Point2)>[];
    for (int i = 0; i < 4; i++) {
      final Point2 a = q[i];
      final Point2 b = q[(i + 1) % 4];
      final double len = a.distanceTo(b);
      if (len < 1) {
        return null;
      }
      final double ux = (b.x - a.x) / len;
      final double uy = (b.y - a.y) / len;
      double nx = -uy;
      double ny = ux;
      final double mx = (a.x + b.x) / 2;
      final double my = (a.y + b.y) / 2;
      if ((cx - mx) * nx + (cy - my) * ny > 0) {
        nx = -nx;
        ny = -ny;
      }
      final double span = math.max(3.0, math.min(6.0, len / 12));
      final int steps = (span * 4).toInt();
      final int m = math.max(4, len ~/ 2);
      final List<Point2> pts = <Point2>[];
      final List<double> dist = List<double>.filled(2 * steps + 1, 0);
      final List<double> vals = List<double>.filled(2 * steps + 1, 0);
      for (int k = 0; k < m; k++) {
        final double s = 0.15 + 0.7 * k / (m - 1);
        final double px = a.x + (b.x - a.x) * s;
        final double py = a.y + (b.y - a.y) * s;
        bool ok = true;
        for (int j = -steps; j <= steps; j++) {
          final double d = j / 4;
          final double? v = img.sample(px + nx * d, py + ny * d);
          if (v == null) {
            ok = false;
            break;
          }
          dist[j + steps] = d;
          vals[j + steps] = v;
        }
        if (!ok) {
          continue;
        }
        final int half = (2 * steps + 1) ~/ 2;
        double vin = double.infinity;
        for (int j = 0; j < half; j++) {
          vin = math.min(vin, vals[j]);
        }
        double vout = double.negativeInfinity;
        for (int j = half; j < vals.length; j++) {
          vout = math.max(vout, vals[j]);
        }
        if (vout - vin < 10) {
          continue;
        }
        final double mid = (vin + vout) / 2;
        double? cross;
        for (int j = 0; j < vals.length - 1; j++) {
          final double v0 = vals[j];
          final double v1 = vals[j + 1];
          if (v0 < mid && mid <= v1) {
            cross = dist[j] + (mid - v0) / (v1 - v0) * (dist[j + 1] - dist[j]);
          }
        }
        if (cross != null) {
          pts.add(Point2(px + nx * cross, py + ny * cross));
        }
      }
      final (Point2, Point2)? line = fitLine(pts);
      if (line == null) {
        return null;
      }
      lines.add(line);
    }
    final List<Point2> out = <Point2>[];
    for (int i = 0; i < 4; i++) {
      final Point2? p = intersect(lines[(i + 3) % 4], lines[i]);
      if (p == null) {
        return null;
      }
      out.add(p);
    }
    return out;
  }

  // --- decode ------------------------------------------------------------------

  int? _decode(GrayImage img, List<Point2> q) {
    final Homography? hm = Homography.fromPoints(const <Point2>[
      Point2(0, 0),
      Point2(6, 0),
      Point2(6, 6),
      Point2(0, 6),
    ], q);
    if (hm == null) {
      return null;
    }
    final List<double> cells = List<double>.filled(36, 0);
    double lo = double.infinity;
    double hi = double.negativeInfinity;
    const List<double> offs = <double>[0.3, 0.5, 0.7];
    for (int r = 0; r < 6; r++) {
      for (int c = 0; c < 6; c++) {
        double acc = 0;
        for (final double dy in offs) {
          for (final double dx in offs) {
            final Point2 p = hm.map(c + dx, r + dy);
            final double? v = img.sample(p.x, p.y);
            if (v == null) {
              return null;
            }
            acc += v;
          }
        }
        final double v = acc / 9;
        cells[r * 6 + c] = v;
        lo = math.min(lo, v);
        hi = math.max(hi, v);
      }
    }
    if (hi - lo < config.minContrast) {
      return null;
    }
    final double th = (lo + hi) / 2;
    int lightBorder = 0;
    for (int r = 0; r < 6; r++) {
      for (int c = 0; c < 6; c++) {
        if ((r == 0 || r == 5 || c == 0 || c == 5) && cells[r * 6 + c] > th) {
          lightBorder++;
        }
      }
    }
    if (lightBorder > 1) {
      return null;
    }
    int bits = 0;
    for (int r = 1; r < 5; r++) {
      for (int c = 1; c < 5; c++) {
        bits = (bits << 1) | (cells[r * 6 + c] > th ? 1 : 0);
      }
    }
    return bits;
  }

  static double _signedArea(List<Point2> p) {
    double s = 0;
    for (int i = 0; i < p.length; i++) {
      final Point2 a = p[i];
      final Point2 b = p[(i + 1) % p.length];
      s += a.x * b.y - b.x * a.y;
    }
    return s / 2;
  }
}

class _Component {
  _Component(this.label, int x, int y)
      : minX = x,
        maxX = x,
        minY = y,
        maxY = y;

  final int label;
  int count = 0;
  int minX;
  int maxX;
  int minY;
  int maxY;

  void add(int x, int y) {
    count++;
    if (x < minX) {
      minX = x;
    }
    if (x > maxX) {
      maxX = x;
    }
    if (y < minY) {
      minY = y;
    }
    if (y > maxY) {
      maxY = y;
    }
  }
}

/// Convex hull (Andrew's monotone chain), counter-clockwise in a y-up frame.
List<Point2> convexHull(List<Point2> input) {
  final List<Point2> pts = List<Point2>.of(input)
    ..sort((Point2 a, Point2 b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
  final List<Point2> unique = <Point2>[];
  for (final Point2 p in pts) {
    if (unique.isEmpty || unique.last.x != p.x || unique.last.y != p.y) {
      unique.add(p);
    }
  }
  if (unique.length < 3) {
    return unique;
  }
  double cross(Point2 o, Point2 a, Point2 b) =>
      (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);
  final List<Point2> lower = <Point2>[];
  for (final Point2 p in unique) {
    while (lower.length >= 2 && cross(lower[lower.length - 2], lower.last, p) <= 0) {
      lower.removeLast();
    }
    lower.add(p);
  }
  final List<Point2> upper = <Point2>[];
  for (final Point2 p in unique.reversed) {
    while (upper.length >= 2 && cross(upper[upper.length - 2], upper.last, p) <= 0) {
      upper.removeLast();
    }
    upper.add(p);
  }
  return <Point2>[
    ...lower.sublist(0, lower.length - 1),
    ...upper.sublist(0, upper.length - 1),
  ];
}

double polygonArea(List<Point2> p) {
  double s = 0;
  for (int i = 0; i < p.length; i++) {
    final Point2 a = p[i];
    final Point2 b = p[(i + 1) % p.length];
    s += a.x * b.y - b.x * a.y;
  }
  return s.abs() / 2;
}

/// Largest-area quadrilateral with vertices on [hull] (in hull order), and
/// its area.
(List<Point2>, double)? largestQuad(List<Point2> hull) {
  final int n = hull.length;
  if (n < 4) {
    return null;
  }
  double tri(Point2 a, Point2 b, Point2 c) =>
      ((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)).abs() / 2;
  double best = 0;
  List<Point2>? bestQuad;
  for (int i = 0; i < n; i++) {
    for (int k = i + 2; k < n; k++) {
      if (i == 0 && k == n - 1) {
        continue;
      }
      double bj = -1;
      int jBest = -1;
      for (int j = i + 1; j < k; j++) {
        final double a = tri(hull[i], hull[j], hull[k]);
        if (a > bj) {
          bj = a;
          jBest = j;
        }
      }
      double bl = -1;
      int lBest = -1;
      for (int l = k + 1; l < n + i; l++) {
        final int li = l % n;
        final double a = tri(hull[i], hull[li], hull[k]);
        if (a > bl) {
          bl = a;
          lBest = li;
        }
      }
      if (jBest < 0 || lBest < 0) {
        continue;
      }
      final double area = bj + bl;
      if (area > best) {
        best = area;
        bestQuad = <Point2>[hull[i], hull[jBest], hull[k], hull[lBest]];
      }
    }
  }
  return bestQuad == null ? null : (bestQuad, best);
}

/// Total-least-squares line through [pts]: (centroid, unit direction).
(Point2, Point2)? fitLine(List<Point2> pts) {
  if (pts.length < 3) {
    return null;
  }
  double mx = 0;
  double my = 0;
  for (final Point2 p in pts) {
    mx += p.x;
    my += p.y;
  }
  mx /= pts.length;
  my /= pts.length;
  double sxx = 0;
  double sxy = 0;
  double syy = 0;
  for (final Point2 p in pts) {
    final double dx = p.x - mx;
    final double dy = p.y - my;
    sxx += dx * dx;
    sxy += dx * dy;
    syy += dy * dy;
  }
  // Principal direction of the 2×2 scatter matrix.
  final double angle = 0.5 * math.atan2(2 * sxy, sxx - syy);
  return (Point2(mx, my), Point2(math.cos(angle), math.sin(angle)));
}

/// Intersection of two lines given as (point, direction), or null if
/// parallel.
Point2? intersect((Point2, Point2) l1, (Point2, Point2) l2) {
  final Point2 p = l1.$1;
  final Point2 d = l1.$2;
  final Point2 q = l2.$1;
  final Point2 e = l2.$2;
  final double det = d.x * (-e.y) - (-e.x) * d.y;
  if (det.abs() < 1e-12) {
    return null;
  }
  final double bx = q.x - p.x;
  final double by = q.y - p.y;
  final double t = (bx * (-e.y) - (-e.x) * by) / det;
  return Point2(p.x + d.x * t, p.y + d.y * t);
}

import 'dart:math' as math;

import '../../core/spec_config.dart';
import '../vision/geometry.dart';
import 'eval_input.dart';

/// Read-only helpers over the camera samples of one test (T1, T12).
class TrackView {
  TrackView(this.samples)
      : _visible = <CamSample>[
          for (final CamSample s in samples)
            if (s.visible) s,
        ];

  final List<CamSample> samples;
  final List<CamSample> _visible;

  static const Duration _eps = Duration(microseconds: 1);

  List<CamSample> get visible => _visible;

  /// Last visible sample at or before [t].
  CamSample? lastSeenAt(Duration t) {
    CamSample? found;
    for (final CamSample s in _visible) {
      if (s.t > t) {
        break;
      }
      found = s;
    }
    return found;
  }

  /// Position at [t]: the last sighting, if not older than
  /// [SpecConfig.markerLostAfter].
  Point2? positionAt(Duration t) {
    final CamSample? s = lastSeenAt(t);
    if (s == null || t - s.t > SpecConfig.markerLostAfter) {
      return null;
    }
    return s.position;
  }

  /// Visible samples in (from, to].
  List<CamSample> visibleIn(Duration from, Duration to) => <CamSample>[
        for (final CamSample s in _visible)
          if (s.t > from && s.t <= to) s,
      ];

  /// T1 at [t] (same rule as the live tracker): visible samples of the
  /// 1 s window ending at [t], window covered at both ends, no gap over
  /// [SpecConfig.markerLostAfter], largest pairwise distance within
  /// [SpecConfig.stillRangeM]. Null when it cannot be decided.
  bool? stillAt(Duration t) {
    final Duration from = t - SpecConfig.stillWindow;
    final List<CamSample> win = <CamSample>[
      for (final CamSample s in _visible)
        if (s.t >= from && s.t <= t) s,
    ];
    if (win.length < 2) {
      return null;
    }
    if (win.first.t - from > SpecConfig.stillCoverageGap ||
        t - win.last.t > SpecConfig.stillCoverageGap) {
      return null;
    }
    for (int i = 1; i < win.length; i++) {
      if (win[i].t - win[i - 1].t > SpecConfig.markerLostAfter) {
        return null;
      }
    }
    double maxSq = 0;
    for (int i = 0; i < win.length; i++) {
      for (int j = i + 1; j < win.length; j++) {
        final Point2 d = win[i].position! - win[j].position!;
        maxSq = math.max(maxSq, d.x * d.x + d.y * d.y);
      }
    }
    return math.sqrt(maxSq) <= SpecConfig.stillRangeM + 1e-9;
  }

  /// Still intervals up to [until]: (start, end) where start is the start
  /// of the first still window (T1: "hareketsiz aralığın başlangıcı") and
  /// end the last sample at which T1 holds.
  List<(Duration, Duration)> stillRuns(Duration until) {
    final List<(Duration, Duration)> runs = <(Duration, Duration)>[];
    Duration? start;
    Duration? end;
    for (final CamSample s in _visible) {
      if (s.t > until) {
        break;
      }
      if (stillAt(s.t) ?? false) {
        start ??= _clamp(s.t - SpecConfig.stillWindow);
        end = s.t;
      } else if (start != null) {
        runs.add((start, end!));
        start = null;
        end = null;
      }
    }
    if (start != null) {
      runs.add((start, end!));
    }
    return runs;
  }

  /// T12 losses in [0, until]: (last sighting, next sighting or until),
  /// longer than [SpecConfig.markerLostAfter]. A marker never seen is one
  /// loss from 0.
  List<(Duration, Duration)> losses(Duration until) {
    final List<(Duration, Duration)> out = <(Duration, Duration)>[];
    Duration last = Duration.zero;
    for (final CamSample s in _visible) {
      if (s.t > until) {
        break;
      }
      if (s.t - last > SpecConfig.markerLostAfter) {
        out.add((last, s.t));
      }
      last = s.t;
    }
    if (until - last > SpecConfig.markerLostAfter) {
      out.add((last, until));
    }
    return out;
  }

  /// Whether a T12 loss overlaps [from, to].
  bool lostDuring(Duration from, Duration to) {
    for (final (Duration a, Duration b) in losses(to)) {
      if (a < to + _eps && b > from - _eps) {
        return true;
      }
    }
    return false;
  }

  /// Median position of the visible samples in the 1 s window ending at
  /// [t] (T7 P_son), or null.
  Point2? medianWindow(Duration t) {
    final List<CamSample> win =
        visibleIn(t - SpecConfig.stillWindow - _eps, t);
    if (win.isEmpty) {
      return null;
    }
    double med(Iterable<double> v) {
      final List<double> s = v.toList()..sort();
      final int n = s.length;
      return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
    }

    return Point2(
      med(win.map((CamSample s) => s.position!.x)),
      med(win.map((CamSample s) => s.position!.y)),
    );
  }

  static Duration _clamp(Duration d) => d.isNegative ? Duration.zero : d;
}

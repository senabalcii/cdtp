import 'dart:math' as math;

import '../../core/format.dart';
import '../../core/spec_config.dart';
import '../task/test_task.dart';
import '../vision/geometry.dart';
import 'eval_input.dart';
import 'eval_result.dart';
import 'track_view.dart';

/// Task evaluation engine (MD-10): docs/task-criteria.md v2.4 as a pure
/// function of the recorded test. Decision only from [Ş]/[U] rows; a row
/// that cannot be measured fails the test with the reason written.
///
/// Throws [DeclarationRequired] when the box was "belirsiz" (O2) and no
/// S5 answer was given.
Evaluation evaluateTest(EvalInput input) => _Evaluator(input).run();

/// Time of the first robot fall up to [EvalInput.end] (telemetry or
/// camera, see [_Evaluator._fall]); null when the robot has not fallen.
/// Used live to end the test at once (MD-13).
Duration? robotFallAt(EvalInput input) =>
    _Evaluator(input)._fall(Duration.zero, input.end + _tiny).$1;

const double _eps = 1e-9;
const Duration _tiny = Duration(microseconds: 1);

String _s(Duration d) => formatSeconds(d, digits: 1);
String _m(double m) => formatMetres(m);
double _sec(Duration d) => d.inMicroseconds / 1e6;

class _Evaluator {
  _Evaluator(this.input) : track = TrackView(input.camera);

  final EvalInput input;
  final TrackView track;
  final List<CriterionResult> rows = <CriterionResult>[];
  final List<String> reasons = <String>[];
  bool timedOut = false;

  Evaluation run() {
    final Duration until;
    StepTimes? steps;
    switch (input.task) {
      case TaskKind.staticBalance:
        until = _g1();
      case TaskKind.guidance:
        until = _g2();
      case TaskKind.charging:
        until = _g3(SpecConfig.chargingTimeout).$1;
      case TaskKind.integrated:
        final (Duration u, StepTimes st) = _g4();
        until = u;
        steps = st;
    }
    if (input.task != TaskKind.staticBalance) {
      _o1(Duration.zero, until);
    }
    _o2(until);
    _o5(until);
    // Decision rows first, failed / unmeasurable on top.
    int rank(CriterionResult r) => !r.decides
        ? 3
        : r.status == EvalStatus.failed
            ? 0
            : r.status == EvalStatus.unmeasurable
                ? 1
                : 2;
    final List<CriterionResult> ordered = List<CriterionResult>.of(rows);
    final Map<CriterionResult, int> index = <CriterionResult, int>{
      for (int i = 0; i < rows.length; i++) rows[i]: i,
    };
    ordered.sort((CriterionResult a, CriterionResult b) {
      final int c = rank(a).compareTo(rank(b));
      return c != 0 ? c : index[a]!.compareTo(index[b]!);
    });
    for (final CriterionResult r in ordered) {
      if (!r.decides) {
        continue;
      }
      if (r.status == EvalStatus.failed) {
        reasons.add(r.note ?? r.name);
      } else if (r.status == EvalStatus.unmeasurable) {
        reasons.add('ölçülemedi: ${r.name}');
      }
    }
    final bool passed = !timedOut &&
        ordered.every((CriterionResult r) =>
            !r.decides || r.status == EvalStatus.met);
    return Evaluation(
      passed: passed,
      criteria: ordered,
      reasons: passed ? const <String>[] : _dedupe(reasons),
      evaluatedUntil: until,
      steps: steps,
      timedOut: timedOut,
    );
  }

  static List<String> _dedupe(List<String> v) {
    final List<String> out = <String>[];
    for (final String s in v) {
      if (!out.contains(s)) {
        out.add(s);
      }
    }
    return out;
  }

  void _row(
    String id,
    String name,
    EvalTag tag,
    EvalSource source,
    EvalStatus status, {
    String? measured,
    String? threshold,
    String? note,
  }) {
    rows.add(CriterionResult(
      id: id,
      name: name,
      tag: tag,
      source: source,
      status: status,
      measured: measured,
      threshold: threshold,
      note: note,
    ));
  }

  EvalStatus _ok(bool v) => v ? EvalStatus.met : EvalStatus.failed;

  // --- T10 ------------------------------------------------------------------

  /// First fall in [from, to): telemetry |tilt| ≥ 45° or fall state, or
  /// the camera (T10): the robot tilted ≥ 45° or its marker ≥ 0,15 m
  /// lower, in two frames in a row or right before the marker was lost
  /// (a robot lying down hides its marker). The camera counts even while
  /// telemetry arrives, because the robot may send no tilt (`NA`).
  /// Returns (time, source, covered); covered is false when a telemetry gap
  /// without tilt could not be covered by the camera.
  (Duration?, EvalSource, bool) _fall(Duration from, Duration to) {
    Duration? first;
    EvalSource source = EvalSource.telemetry;
    for (final TelemetrySample s in input.telemetry) {
      if (s.receivedAt < from || s.receivedAt >= to) {
        continue;
      }
      final double? tilt = s.tiltDeg;
      if ((tilt != null && tilt.abs() >= SpecConfig.fallTiltDeg - _eps) ||
          s.fallenState) {
        first = s.receivedAt;
        break;
      }
    }
    final Duration? cam = _cameraFall(from, to);
    if (cam != null && (first == null || cam < first)) {
      first = cam;
      source = EvalSource.camera;
    }
    bool covered = true;
    for (final (Duration a, Duration b)
        in _telemetryGaps(from, to, tiltOnly: true)) {
      final bool seen = track.visible.any((CamSample c) => c.t >= a && c.t <= b) &&
          !track.lostDuring(a, b);
      if (!seen) {
        covered = false;
      }
    }
    return (first, source, covered);
  }

  bool _looksFallen(CamSample c) =>
      (c.tiltDeg != null && c.tiltDeg! >= SpecConfig.fallTiltDeg - _eps) ||
      (c.heightM != null && c.heightM! <= -SpecConfig.cameraFallDropM + _eps);

  Duration? _cameraFall(Duration from, Duration to) {
    final List<CamSample> v = track.visible;
    for (int i = 0; i < v.length; i++) {
      final CamSample c = v[i];
      if (c.t < from || c.t >= to || !_looksFallen(c)) {
        continue;
      }
      final CamSample? next = i + 1 < v.length ? v[i + 1] : null;
      final bool confirmed = next != null && next.t < to
          ? (_looksFallen(next) ||
              next.t - c.t > SpecConfig.markerLostAfter)
          : to - c.t > SpecConfig.markerLostAfter;
      if (confirmed) {
        return c.t;
      }
    }
    return null;
  }

  /// T11 gaps > 2,00 s between telemetry arrivals inside [from, to]; also
  /// from [from] to the first and from the last to [to].
  List<(Duration, Duration)> _telemetryGaps(Duration from, Duration to,
      {bool tiltOnly = false}) {
    final List<(Duration, Duration)> gaps = <(Duration, Duration)>[];
    Duration last = from;
    for (final TelemetrySample s in input.telemetry) {
      if (tiltOnly && s.tiltDeg == null && !s.fallenState) {
        continue;
      }
      if (s.receivedAt <= from) {
        last = s.receivedAt > last ? s.receivedAt : last;
        continue;
      }
      if (s.receivedAt > to) {
        break;
      }
      if (s.receivedAt - last > SpecConfig.linkLostAfter) {
        gaps.add((last, s.receivedAt));
      }
      last = s.receivedAt;
    }
    if (to - last > SpecConfig.linkLostAfter) {
      gaps.add((last, to));
    }
    return gaps;
  }

  void _o1(Duration from, Duration to) {
    final (Duration? fall, EvalSource src, bool covered) = _fall(from, to);
    if (fall != null) {
      _row('O1', 'Robot düşmedi', EvalTag.spec, src, EvalStatus.failed,
          measured: 'düştü (${_s(fall)})',
          threshold: '|eğim| < ${formatDegrees(SpecConfig.fallTiltDeg)}',
          note: 'Robot düştü (${_s(fall)})');
    } else if (!covered) {
      _row('O1', 'Robot düşmedi', EvalTag.spec, EvalSource.telemetry,
          EvalStatus.unmeasurable,
          threshold: '|eğim| < ${formatDegrees(SpecConfig.fallTiltDeg)}',
          note: 'telemetri ve kamera aynı anda yok');
    } else {
      _row('O1', 'Robot düşmedi', EvalTag.spec, src, EvalStatus.met,
          measured: 'düşmedi',
          threshold: '|eğim| < ${formatDegrees(SpecConfig.fallTiltDeg)}');
    }
  }

  // --- O2 box ---------------------------------------------------------------

  void _o2(Duration until) {
    const String name = 'İlaç kutusu robotta';
    final Duration? fallen = input.boxFallenAt;
    if (fallen != null && fallen <= until) {
      _row('O2', name, EvalTag.spec, EvalSource.camera, EvalStatus.failed,
          measured: 'ayrıldı (${_s(fallen)})',
          threshold: '≤ ${_m(SpecConfig.boxSeparationM)} kayma',
          note: 'Kutu düştü (kamera)');
      return;
    }
    // Box marker out of view longer than 2 s (or never seen): uncertain.
    Duration last = Duration.zero;
    bool uncertain = false;
    for (final CamSample c in input.camera) {
      if (c.t > until) {
        break;
      }
      if (c.boxSeen) {
        if (c.t - last > SpecConfig.boxUncertainAfter) {
          uncertain = true;
        }
        last = c.t;
      }
    }
    if (until - last > SpecConfig.boxUncertainAfter) {
      uncertain = true;
    }
    if (!uncertain) {
      _row('O2', name, EvalTag.spec, EvalSource.camera, EvalStatus.met,
          measured: 'robotta',
          threshold: '≤ ${_m(SpecConfig.boxSeparationM)} kayma');
      return;
    }
    switch (input.declaration) {
      case null:
        throw const DeclarationRequired();
      case PayloadDeclaration.onBoard:
        _row('O2', name, EvalTag.spec, EvalSource.declaration, EvalStatus.met,
            measured: 'robotta (beyan)', note: 'kutu etiketi görünmedi');
      case PayloadDeclaration.dropped:
        _row('O2', name, EvalTag.spec, EvalSource.declaration,
            EvalStatus.failed,
            measured: 'düştü (beyan)', note: 'Kutu düştü (kullanıcı beyanı)');
    }
  }

  void _o5(Duration until) {
    final List<(Duration, Duration)> gaps =
        _telemetryGaps(Duration.zero, until);
    final int n = input.telemetry
        .where((TelemetrySample s) => s.receivedAt <= until)
        .length;
    final double secs = _sec(until);
    _row('O5', 'Bağlantı kopmaları, veri sıklığı', EvalTag.info,
        EvalSource.telemetry, EvalStatus.info,
        measured: '${gaps.length} kopma · '
            '${secs > 0 ? formatDecimal(n / secs, 1) : '0,0'} Hz');
  }

  // --- G1 -------------------------------------------------------------------

  Duration _g1() {
    final Duration hold = SpecConfig.staticBalanceDuration;
    final Duration windowEnd = input.end < hold ? input.end : hold;
    final (Duration? fall, EvalSource src, bool covered) =
        _fall(Duration.zero, windowEnd);
    final String threshold = '0 – ${_s(hold)} düşme yok';
    if (fall != null) {
      _row('G1.balance', 'Düşmeden geçen süre', EvalTag.spec, src,
          EvalStatus.failed,
          measured: _s(fall), threshold: threshold,
          note: 'Robot ${_s(fall)}\'de düştü');
    } else if (!covered) {
      _row('G1.balance', 'Düşmeden geçen süre', EvalTag.spec,
          EvalSource.telemetry, EvalStatus.unmeasurable,
          threshold: threshold, note: 'telemetri ve kamera aynı anda yok');
    } else if (input.end < hold) {
      _row('G1.balance', 'Düşmeden geçen süre', EvalTag.spec,
          EvalSource.clock, EvalStatus.failed,
          measured: _s(input.end), threshold: threshold,
          note: 'Test ${_s(input.end)}\'de bitirildi');
    } else {
      _row('G1.balance', 'Düşmeden geçen süre', EvalTag.spec, src,
          EvalStatus.met,
          measured: '≥ ${_s(hold)}', threshold: threshold);
    }
    // [B] values.
    final (Duration? lateFall, _, _) = _fall(hold, input.end + _tiny);
    if (lateFall != null) {
      _row('G1.late', '${_s(hold)} sonrası', EvalTag.info,
          EvalSource.telemetry, EvalStatus.info,
          measured: '${_s(lateFall)}\'de düştü');
    }
    _row('G1.tilt', 'En büyük |eğim|', EvalTag.info, EvalSource.telemetry,
        EvalStatus.info,
        measured: _maxTiltText(windowEnd));
    _row('G1.drift', 'Başlangıçtan en büyük uzaklaşma', EvalTag.info,
        EvalSource.camera, EvalStatus.info,
        measured: input.calibrated ? _m(_maxDistance(windowEnd)) : 'ölçülmedi',
        note: input.calibrated ? null : 'kalibrasyon yok');
    return input.end;
  }

  /// Largest |tilt| up to [until], or "ölçülmedi" when the robot sent no
  /// tilt value (`NA`).
  String _maxTiltText(Duration until) {
    double? maxTilt;
    for (final TelemetrySample s in input.telemetry) {
      final double? tilt = s.tiltDeg;
      if (s.receivedAt <= until && tilt != null) {
        maxTilt = math.max(maxTilt ?? 0, tilt.abs());
      }
    }
    return maxTilt == null ? 'ölçülmedi' : '${formatDecimal(maxTilt, 1)}°';
  }

  double _maxDistance(Duration until) {
    double m = 0;
    for (final CamSample c in track.visible) {
      if (c.t > until) {
        break;
      }
      final Point2 p = c.position!;
      m = math.max(m, math.sqrt(p.x * p.x + p.y * p.y));
    }
    return m;
  }

  Duration? _moveStart(Duration until) {
    for (final CamSample c in track.visible) {
      if (c.t > until) {
        break;
      }
      final Point2 p = c.position!;
      if (math.sqrt(p.x * p.x + p.y * p.y) >= SpecConfig.moveStartM - _eps) {
        return c.t;
      }
    }
    return null;
  }

  // --- G2 -------------------------------------------------------------------

  Duration _g2() {
    final Duration hold = SpecConfig.guidanceStopHold;
    final Duration? moved = _moveStart(input.end);
    // Automatic end (MD-13 rule): after T2, ≥ 0,80 m away and still for
    // 3 s. The first moment this holds ends the measurement.
    Duration? done;
    if (moved != null) {
      for (final (Duration a, Duration b) in track.stillRuns(input.end)) {
        final Duration ready = a + hold;
        if (ready > b + _tiny || a < moved) {
          continue;
        }
        final Point2? p = track.positionAt(ready);
        if (p != null && _len(p) >= SpecConfig.minDistanceM - _eps) {
          done = ready;
          break;
        }
      }
    }
    final Duration until = done ?? input.end;
    if (done == null && input.end >= SpecConfig.guidanceTimeout) {
      timedOut = true;
      reasons.add('zaman aşımı (${_s(SpecConfig.guidanceTimeout)})');
    } else if (done != null && done > SpecConfig.guidanceTimeout) {
      timedOut = true;
      reasons.add('zaman aşımı (${_s(SpecConfig.guidanceTimeout)})');
    }

    final Point2? last = track.positionAt(until);
    // Direction (T4)
    final ExpectedDirection? want = input.direction;
    if (last == null) {
      _row('G2.direction', 'Hareket yönü', EvalTag.spec, EvalSource.camera,
          EvalStatus.unmeasurable, threshold: _dirLabel(want));
      _row('G2.distance', 'Mesafe', EvalTag.spec, EvalSource.camera,
          EvalStatus.unmeasurable, threshold: _range());
    } else {
      final ExpectedDirection got =
          last.x >= 0 ? ExpectedDirection.forward : ExpectedDirection.backward;
      _row('G2.direction', 'Hareket yönü', EvalTag.spec, EvalSource.camera,
          _ok(want == null || got == want),
          measured: _dirLabel(got),
          threshold: '= ${_dirLabel(want)}',
          note: want != null && got != want
              ? 'Yön yanlış (${_dirLabel(got)})'
              : null);
      final double d = _len(last);
      _row('G2.distance', 'Mesafe', EvalTag.spec, EvalSource.camera,
          _ok(SpecConfig.isDistanceInRange(d)),
          measured: _m(d),
          threshold: _range(),
          note: SpecConfig.isDistanceInRange(d)
              ? null
              : 'Mesafe aralık dışında (${_m(d)})');
    }
    // Stop at the final position (≥ 3,0 s)
    final String holdText = '≥ ${_s(hold)}';
    if (track.lostDuring(until - hold, until)) {
      _row('G2.stop', 'Son konumda durma', EvalTag.spec, EvalSource.camera,
          EvalStatus.unmeasurable,
          threshold: holdText, note: 'işaretçi kayboldu');
    } else {
      Duration stopped = Duration.zero;
      for (final (Duration a, Duration b) in track.stillRuns(until)) {
        if (until - b <= SpecConfig.stillCoverageGap) {
          stopped = until - a;
        }
      }
      final bool ok = stopped >= hold - _tiny;
      _row('G2.stop', 'Son konumda durma', EvalTag.spec, EvalSource.camera,
          _ok(ok),
          measured: _s(stopped),
          threshold: holdText,
          note: ok ? null : 'Son konumda ${_s(stopped)} durdu');
    }
    // [B]
    if (last != null) {
      _row('G2.lateral', 'Yanal sapma', EvalTag.info, EvalSource.camera,
          EvalStatus.info,
          measured: _m(last.y.abs()));
    }
    final double? turn = _maxTurn(until);
    if (turn != null) {
      _row('G2.turn', 'Dönüş miktarı', EvalTag.info, EvalSource.camera,
          EvalStatus.info,
          measured: '${formatDecimal(turn, 0)}°');
    }
    final int stops = track
        .stillRuns(until)
        .where(((Duration, Duration) r) => moved != null && r.$1 >= moved)
        .length;
    _row('G2.stops', 'Duraklar', EvalTag.info, EvalSource.camera,
        EvalStatus.info,
        measured: '$stops');
    if (moved != null && last != null) {
      final double secs = _sec(until - moved);
      _row('G2.speed', 'Süre, ortalama hız', EvalTag.info, EvalSource.clock,
          EvalStatus.info,
          measured: '${_s(until - moved)} · '
              '${secs > 0 ? formatDecimal(_len(last) / secs, 2) : '0,00'} m/s');
    }
    return until;
  }

  static double _len(Point2 p) => math.sqrt(p.x * p.x + p.y * p.y);

  static String _range() => '${formatDecimal(SpecConfig.minDistanceM, 2)} – '
      '${_m(SpecConfig.maxDistanceM)}';

  static String _dirLabel(ExpectedDirection? d) => switch (d) {
        ExpectedDirection.forward => 'İleri',
        ExpectedDirection.backward => 'Geri',
        null => '—',
      };

  double? _maxTurn(Duration until) {
    double? m;
    for (final CamSample c in track.visible) {
      if (c.t > until) {
        break;
      }
      final double? h = c.headingDeg;
      if (h != null) {
        m = math.max(m ?? 0, h.abs());
      }
    }
    return m;
  }

  // --- G3 / A5 --------------------------------------------------------------

  /// T8: first charging start (robot event, else the telemetry change;
  /// then the start of the interval, robot-favourable, "yaklaşık").
  (Duration?, bool, int) _chargeStart() {
    if (input.chargeStarts.isNotEmpty) {
      return (input.chargeStarts.first, false, input.chargeStarts.length);
    }
    for (int i = 0; i < input.telemetry.length; i++) {
      final TelemetrySample s = input.telemetry[i];
      if (s.charging == true) {
        final Duration at = i == 0 ? s.at : input.telemetry[i - 1].at;
        return (at, true, 1);
      }
    }
    return (null, false, 0);
  }

  bool _inStation(Point2 p, Point2 station) =>
      p.distanceTo(station) <= SpecConfig.stationRadiusM + _eps;

  /// G3 rule; returns (measurement end, arrival time, charge time).
  (Duration, Duration?, Duration?) _g3(Duration timeout, {String prefix = 'G3'}) {
    final Point2? station = input.station;
    final (Duration? chargeAt, bool approx, int starts) = _chargeStart();
    final bool chargeInTime = chargeAt != null && chargeAt <= timeout;

    // End of measurement (G3 end rule).
    Duration until = input.end;
    if (chargeInTime) {
      final Duration latest = chargeAt + SpecConfig.chargeStartWithin;
      Duration? end;
      for (final CamSample c in track.visible) {
        if (c.t < chargeAt) {
          continue;
        }
        if (c.t > latest) {
          break;
        }
        if ((track.stillAt(c.t) ?? false) &&
            station != null &&
            _inStation(c.position!, station)) {
          end = c.t;
          break;
        }
      }
      if ((track.stillAt(chargeAt) ?? false) &&
          station != null &&
          track.positionAt(chargeAt) != null &&
          _inStation(track.positionAt(chargeAt)!, station)) {
        end = chargeAt;
      }
      until = end ?? latest;
      if (input.end < until) {
        until = input.end;
      }
    } else if (input.end >= timeout) {
      timedOut = true;
    }

    // P_son (T7)
    final bool stillAtEnd = track.stillAt(until) ?? false;
    final Point2? pEnd =
        track.lostDuring(until - SpecConfig.stillWindow, until)
            ? null
            : track.medianWindow(until);
    final String note = stillAtEnd ? '' : 'robot durmadı';

    final String radius = '≤ ${_m(SpecConfig.stationRadiusM)}';
    final String deltaMax = '≤ ${_s(SpecConfig.chargeStartWithin)}';
    String reasonOrder = '';

    // Robot in the station [U]
    bool inStation = false;
    if (station == null || pEnd == null) {
      _row('$prefix.station', 'Robot istasyonda', EvalTag.measurement,
          EvalSource.camera, EvalStatus.unmeasurable,
          threshold: radius,
          note: station == null ? 'istasyon noktası yok' : 'işaretçi kayıp');
    } else {
      final double d = pEnd.distanceTo(station);
      inStation = d <= SpecConfig.stationRadiusM + _eps;
      _row('$prefix.station', 'Robot istasyonda', EvalTag.measurement,
          EvalSource.camera, _ok(inStation),
          measured: _m(d),
          threshold: radius,
          note: inStation
              ? (note.isEmpty ? null : note)
              : 'Robot istasyonda değil (${_m(d)})');
      if (!inStation) {
        reasonOrder = 'Robot istasyonda değil (${_m(d)})';
      }
    }

    // Arrival (T7: last entry within 0,01 m of P_son)
    Duration? arrival;
    if (pEnd != null) {
      bool inside = false;
      for (final CamSample c in track.visible) {
        if (c.t > until) {
          break;
        }
        final bool now =
            c.position!.distanceTo(pEnd) <= SpecConfig.arrivalRadiusM + _eps;
        if (now && !inside) {
          arrival = c.t;
        }
        inside = now;
      }
    }

    // Charging delay Δ [Ş]
    if (!chargeInTime) {
      _row('$prefix.delta', 'Şarj gecikmesi Δ', EvalTag.spec,
          EvalSource.robotEvent, EvalStatus.failed,
          threshold: deltaMax,
          note: 'Şarj başlamadı (${_s(timeout)} içinde)');
      if (reasonOrder.isEmpty) {
        reasonOrder = 'Şarj başlamadı (${_s(timeout)} içinde)';
      }
    } else if (arrival == null) {
      _row('$prefix.delta', 'Şarj gecikmesi Δ', EvalTag.spec,
          EvalSource.camera, EvalStatus.unmeasurable,
          threshold: deltaMax, note: 'varış anı bulunamadı');
    } else {
      final Duration delta = chargeAt - arrival;
      final bool ok = delta <= SpecConfig.chargeStartWithin + _tiny;
      _row('$prefix.delta', 'Şarj gecikmesi Δ', EvalTag.spec,
          approx ? EvalSource.telemetry : EvalSource.robotEvent, _ok(ok),
          measured: '${_s(delta)} (varış ${_s(arrival)}, şarj ${_s(chargeAt)})',
          threshold: deltaMax,
          note: <String>[
            if (approx) 'yaklaşık',
            if (starts > 1) 'şarj titremesi',
            if (!ok) 'Şarj gecikmesi ${_s(delta)}',
          ].join(' · ').ifEmptyNull());
    }

    // Charging started at the station [U]
    if (chargeInTime) {
      final Point2? atCharge = track.positionAt(chargeAt);
      if (station == null || atCharge == null) {
        _row('$prefix.chargeAtStation', 'Şarj istasyonda başladı',
            EvalTag.measurement, EvalSource.camera, EvalStatus.unmeasurable,
            threshold: radius);
      } else {
        final double d = atCharge.distanceTo(station);
        final bool ok = d <= SpecConfig.stationRadiusM + _eps;
        _row('$prefix.chargeAtStation', 'Şarj istasyonda başladı',
            EvalTag.measurement, EvalSource.camera, _ok(ok),
            measured: _m(d),
            threshold: radius,
            note: ok ? null : 'Şarj istasyon dışında başladı (${_m(d)})');
      }
    }
    if (timedOut && reasonOrder.isNotEmpty) {
      reasons.add(reasonOrder);
    }
    if (timedOut) {
      reasons.add('zaman aşımı (${_s(timeout)})');
    }
    // [B]
    _row('$prefix.tilt', 'En büyük |eğim|', EvalTag.info,
        EvalSource.telemetry, EvalStatus.info,
        measured: _maxTiltText(until));
    return (until, arrival, chargeInTime ? chargeAt : null);
  }

  // --- G4 -------------------------------------------------------------------

  (Duration, StepTimes) _g4() {
    final (Duration until, Duration? arrival, Duration? chargeAt) =
        _g3(SpecConfig.integratedTimeout, prefix: 'G4.A5');
    final Duration? moved = _moveStart(until);
    final Point2? station = input.station;
    final Duration wait = SpecConfig.targetWaitDuration;
    Duration? waitStart;
    Duration? waitEnd;
    Duration bestWait = Duration.zero;
    Duration atStationWait = Duration.zero;
    if (moved != null) {
      for (final (Duration a, Duration b0) in track.stillRuns(until)) {
        if (a < moved) {
          continue;
        }
        final Duration b =
            arrival != null && b0 > arrival ? arrival : b0;
        if (b <= a) {
          continue;
        }
        final List<CamSample> during = track.visibleIn(a, b);
        final bool away = station == null ||
            during.every(
                (CamSample c) => !_inStation(c.position!, station));
        final bool boxOk =
            input.boxFallenAt == null || input.boxFallenAt! > b;
        final Duration len = b - a;
        if (!away) {
          if (len > atStationWait) {
            atStationWait = len;
          }
          continue;
        }
        if (boxOk && len > bestWait) {
          bestWait = len;
          if (len >= wait - _tiny && waitStart == null) {
            waitStart = a;
            waitEnd = b;
          }
        }
      }
    }
    final bool a4 = waitStart != null;
    _row('G4.A4', 'A4 Hedefte bekleme', EvalTag.spec, EvalSource.camera,
        _ok(a4),
        measured: _s(bestWait),
        threshold: '≥ ${_s(wait)}',
        note: a4 ? null : 'Hedefte ${_s(wait)} bekleme yok');
    if (atStationWait > Duration.zero) {
      _row('G4.stationWait', 'İstasyon yanında bekleme', EvalTag.info,
          EvalSource.camera, EvalStatus.info,
          measured: '${_s(atStationWait)} – A4 için sayılmadı');
    }
    // Order T2 → A4 → A5
    final bool order = moved != null &&
        a4 &&
        (arrival == null || waitEnd! <= arrival + _tiny);
    _row('G4.order', 'Sıra T2 → A4 → A5', EvalTag.spec, EvalSource.camera,
        _ok(order),
        note: order ? null : 'Adım sırası sağlanmadı');
    // [B] A1–A3
    final List<(Duration, Duration)> runs = track.stillRuns(until);
    final Duration a1 = runs.isNotEmpty &&
            runs.first.$1 == Duration.zero &&
            (moved == null || runs.first.$2 <= moved)
        ? runs.first.$2
        : Duration.zero;
    _row('G4.A1', 'A1 Başlangıç dengesi', EvalTag.info, EvalSource.camera,
        EvalStatus.info,
        measured: _s(a1));
    _row('G4.A2', 'A2 Taşıma mesafesi', EvalTag.info, EvalSource.camera,
        EvalStatus.info,
        measured: _m(_maxDistance(until)));
    final double? turn = _maxTurn(until);
    _row('G4.A3', 'A3 Yön değiştirme', EvalTag.info, EvalSource.camera,
        EvalStatus.info,
        measured: turn == null ? '—' : '${formatDecimal(turn, 0)}°');
    return (
      until,
      StepTimes(
        moveStarted: moved,
        waitStart: waitStart,
        waitEnd: waitEnd,
        arrival: arrival,
        chargeStart: chargeAt,
      ),
    );
  }
}

extension on String {
  String? ifEmptyNull() => isEmpty ? null : this;
}

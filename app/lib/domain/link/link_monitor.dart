import 'dart:collection';

import '../../core/spec_config.dart';

/// Link state shown to the user (S1, status badge).
enum LinkStatus {
  /// No connection requested.
  disconnected,

  /// Socket is being opened or re-opened.
  connecting,

  /// Telemetry arrives on time.
  connected,

  /// No telemetry for more than [SpecConfig.linkWeakAfter].
  weak,

  /// No telemetry for more than [SpecConfig.linkLostAfter] (T11).
  lost,
}

/// Tracks telemetry freshness, rate and sequence gaps. Pure Dart: time is
/// passed in, so it can be tested without timers.
///
/// Liveness is based on valid telemetry only; pongs and malformed frames do
/// not count, because the specification asks for 1 Hz data, not just an open
/// socket.
class LinkMonitor {
  LinkMonitor({
    this.weakAfter = SpecConfig.linkWeakAfter,
    this.lostAfter = SpecConfig.linkLostAfter,
    this.rateWindow = const Duration(seconds: 10),
  });

  final Duration weakAfter;
  final Duration lostAfter;
  final Duration rateWindow;

  final ListQueue<DateTime> _arrivals = ListQueue<DateTime>();
  DateTime? _lastTelemetryAt;
  DateTime? _connectedAt;
  DateTime? _sessionStartAt;
  bool _telemetrySinceConnect = false;
  int? _lastSeq;

  int _lostCount = 0;
  int _malformedCount = 0;
  int _dropouts = 0;
  Duration _longestGap = Duration.zero;

  /// Telemetry messages missing according to `seq` (across reconnects).
  int get lostCount => _lostCount;

  /// Frames that could not be parsed.
  int get malformedCount => _malformedCount;

  /// Gaps between telemetry longer than [lostAfter] (T11).
  int get dropouts => _dropouts;

  /// Longest gap between two telemetry messages seen so far.
  Duration get longestGap => _longestGap;

  DateTime? get lastTelemetryAt => _lastTelemetryAt;

  /// The user started a new connection session at [at] (pressed "Bağlan").
  /// Forgets everything from earlier sessions, so time spent disconnected by
  /// the user is not counted as lost messages or dropouts.
  void startSession(DateTime at) {
    _arrivals.clear();
    _lastTelemetryAt = null;
    _connectedAt = null;
    _telemetrySinceConnect = false;
    _lastSeq = null;
    _lostCount = 0;
    _malformedCount = 0;
    _dropouts = 0;
    _longestGap = Duration.zero;
    _sessionStartAt = at;
  }

  /// A socket was (re)opened at [at]. Silence is measured from here until the
  /// first telemetry arrives. Sequence tracking continues, because the robot
  /// clock and `seq` survive reconnects.
  void onConnected(DateTime at) {
    _connectedAt = at;
    _telemetrySinceConnect = false;
  }

  /// Valid telemetry with sequence number [seq] arrived at [at].
  void onTelemetry(int? seq, DateTime at) {
    final DateTime? previous = _lastTelemetryAt;
    if (previous != null) {
      final Duration gap = at.difference(previous);
      if (gap > _longestGap) {
        _longestGap = gap;
      }
      if (gap > lostAfter) {
        _dropouts++;
      }
    }
    final int? last = _lastSeq;
    if (seq != null && last != null && seq > last + 1) {
      _lostCount += seq - last - 1;
    }
    // seq <= last means the robot restarted: start counting again. A robot
    // without a counter has no lost-message count.
    _lastSeq = seq;
    _lastTelemetryAt = at;
    _telemetrySinceConnect = true;
    _arrivals.addLast(at);
    _prune(at);
  }

  /// A frame arrived that could not be parsed.
  void onMalformed() {
    _malformedCount++;
  }

  /// Status at [now], based on how fresh the robot data is. Before any
  /// telemetry, silence is measured from the moment the socket opened.
  ///
  /// A reconnect does not reset this: after "Koptu" the status stays "Koptu"
  /// until telemetry arrives again, so the user sees the dropout.
  LinkStatus statusAt(DateTime now) {
    // Without any telemetry yet, silence counts from the session start, so a
    // robot that never sends valid data stays "Koptu" across reconnects.
    final DateTime? since = _lastTelemetryAt ?? _sessionStartAt ?? _connectedAt;
    if (since == null) {
      return LinkStatus.connecting;
    }
    final Duration silence = now.difference(since);
    if (silence > lostAfter) {
      return LinkStatus.lost;
    }
    if (silence > weakAfter) {
      return LinkStatus.weak;
    }
    return _lastTelemetryAt == null ? LinkStatus.connecting : LinkStatus.connected;
  }

  /// Time since the current socket last delivered telemetry (or opened).
  /// Used to decide when to open a fresh connection.
  Duration? connectionSilenceAt(DateTime now) {
    final DateTime? connectedAt = _connectedAt;
    if (connectedAt == null) {
      return null;
    }
    final DateTime? last = _telemetrySinceConnect ? _lastTelemetryAt : null;
    return now.difference(last ?? connectedAt);
  }

  /// Measured telemetry rate over the last [rateWindow], or null with fewer
  /// than two messages.
  double? rateHzAt(DateTime now) {
    final DateTime? last = _lastTelemetryAt;
    if (last == null || now.difference(last) > lostAfter) {
      // No current rate while the data has stopped.
      return null;
    }
    _prune(now);
    if (_arrivals.length < 2) {
      return null;
    }
    final int spanMs = _arrivals.last.difference(_arrivals.first).inMilliseconds;
    if (spanMs <= 0) {
      return null;
    }
    return (_arrivals.length - 1) * 1000 / spanMs;
  }

  void _prune(DateTime now) {
    final DateTime cutoff = now.subtract(rateWindow);
    while (_arrivals.isNotEmpty && _arrivals.first.isBefore(cutoff)) {
      _arrivals.removeFirst();
    }
  }
}

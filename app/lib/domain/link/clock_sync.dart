import 'dart:collection';

/// Maps the robot clock (`t_ms`) to the app clock using ping/pong
/// (task criteria T8; the robot clock comes through the protocol adapter).
///
/// For each pong: rtt = received − sent and
/// offset = robotTime − (sent + rtt / 2). The sample with the smallest
/// round trip among the last [maxSamples] is used, because it has the
/// smallest uncertainty (± rtt / 2).
class ClockSync {
  ClockSync({this.maxSamples = 10});

  final int maxSamples;
  final ListQueue<_Sample> _samples = ListQueue<_Sample>();

  /// Records one ping/pong exchange. Times are milliseconds; [sentMs] and
  /// [receivedMs] on the app clock, [robotMs] on the robot clock.
  void addSample({
    required int sentMs,
    required int receivedMs,
    required int robotMs,
  }) {
    final int rtt = receivedMs - sentMs;
    if (rtt < 0) {
      return;
    }
    _samples.addLast(_Sample(rttMs: rtt, offsetMs: robotMs - (sentMs + rtt / 2)));
    while (_samples.length > maxSamples) {
      _samples.removeFirst();
    }
  }

  _Sample? get _best {
    _Sample? best;
    for (final _Sample s in _samples) {
      if (best == null || s.rttMs < best.rttMs) {
        best = s;
      }
    }
    return best;
  }

  bool get isSynced => _samples.isNotEmpty;

  /// robotTime − appTime, in milliseconds.
  int? get offsetMs => _best?.offsetMs.round();

  /// Round trip of the sample in use; the mapping is accurate to ± half of it.
  int? get bestRttMs => _best?.rttMs;

  /// Converts a robot timestamp to the app clock, or null before the first pong.
  int? robotToAppMs(int robotMs) {
    final int? offset = offsetMs;
    return offset == null ? null : robotMs - offset;
  }

  /// Forget all samples, e.g. when the robot restarts.
  void reset() => _samples.clear();
}

class _Sample {
  const _Sample({required this.rttMs, required this.offsetMs});

  final int rttMs;
  final double offsetMs;
}

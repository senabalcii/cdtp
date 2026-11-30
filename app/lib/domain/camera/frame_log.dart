/// Time stamps of a recording: video start offset and analysis frames,
/// all relative to the test start (MD-6, criterion 3). Pure Dart.
library;

/// Statistics kept for one test recording.
class FrameLog {
  FrameLog({
    required this.testStartedAt,
    this.gapWarning = const Duration(milliseconds: 200),
    this.fpsWindow = const Duration(seconds: 2),
  });

  /// Phone time of "Testi Başlat" (TestRun.startedAt).
  final DateTime testStartedAt;
  final Duration gapWarning;
  final Duration fpsWindow;

  Duration? _videoOffset;
  int _frames = 0;
  Duration? _first;
  Duration? _last;
  Duration _longestGap = Duration.zero;
  int _gaps = 0;
  final List<Duration> _recent = <Duration>[];

  /// Test time of the first video frame: a time `t` in the video file is
  /// test time `videoOffset + t`. Null until the recording has started.
  Duration? get videoOffset => _videoOffset;

  int get frameCount => _frames;

  /// Test time of the first and the last analysis frame.
  Duration? get firstFrameAt => _first;
  Duration? get lastFrameAt => _last;

  /// Longest time between two analysis frames, and how many gaps were
  /// longer than [gapWarning].
  Duration get longestGap => _longestGap;
  int get gapCount => _gaps;

  /// Test time of [at]; never negative.
  Duration testTimeOf(DateTime at) {
    final Duration d = at.difference(testStartedAt);
    return d.isNegative ? Duration.zero : d;
  }

  /// The video file started recording at [at]. Only the first call counts.
  void videoStarted(DateTime at) {
    _videoOffset ??= testTimeOf(at);
  }

  /// An analysis frame arrived at [at]; returns its test time.
  Duration frame(DateTime at) {
    final Duration t = testTimeOf(at);
    final Duration? previous = _last;
    if (previous != null) {
      final Duration gap = t - previous;
      if (gap > _longestGap) {
        _longestGap = gap;
      }
      if (gap > gapWarning) {
        _gaps++;
      }
    }
    _first ??= t;
    _last = t;
    _frames++;
    _recent.add(t);
    while (_recent.isNotEmpty && t - _recent.first > fpsWindow) {
      _recent.removeAt(0);
    }
    return t;
  }

  /// Frame rate over the last [fpsWindow], or null before two frames.
  double? get recentFps {
    if (_recent.length < 2) {
      return null;
    }
    final int us = (_recent.last - _recent.first).inMicroseconds;
    return us <= 0 ? null : (_recent.length - 1) * 1e6 / us;
  }

  /// Average frame rate from the first to the last frame.
  double? get averageFps {
    final Duration? first = _first;
    final Duration? last = _last;
    if (first == null || last == null || _frames < 2) {
      return null;
    }
    final int us = (last - first).inMicroseconds;
    return us <= 0 ? null : (_frames - 1) * 1e6 / us;
  }
}

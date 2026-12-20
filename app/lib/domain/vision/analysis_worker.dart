import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'frame_analyzer.dart';
import 'gray_image.dart';
import 'marker_pose.dart';
import 'motion_tracker.dart';

/// Runs a [FrameAnalyzer] in a long-lived background isolate so the UI
/// isolate never does the image work (review MD-6 Ö6). At most one frame
/// is in flight: frames that arrive while the worker is busy are dropped
/// ([analyze] returns null at once), so the analysis never falls behind.
class AnalysisWorker {
  AnalysisWorker._(this._isolate, this._send, this._receive) {
    _sub = _receive.listen(_onMessage);
  }

  /// Starts the isolate with the camera [intrinsics] and marker [sizes].
  static Future<AnalysisWorker> start({
    required CameraIntrinsics intrinsics,
    MarkerSizes sizes = const MarkerSizes(),
  }) async {
    final ReceivePort receive = ReceivePort();
    final Isolate isolate = await Isolate.spawn<_Init>(
      _main,
      _Init(receive.sendPort, intrinsics, sizes),
      debugName: 'aruco-analysis',
      // The isolate dying sends this; see [_onMessage] (review MD-8 Ö3).
      onExit: receive.sendPort,
      onError: receive.sendPort,
    );
    final Completer<SendPort> ready = Completer<SendPort>();
    late final StreamSubscription<dynamic> first;
    final StreamController<dynamic> rest = StreamController<dynamic>();
    first = receive.listen((dynamic m) {
      if (!ready.isCompleted && m is SendPort) {
        ready.complete(m);
      } else {
        rest.add(m);
      }
    });
    final SendPort send;
    try {
      // An isolate that dies before it answers must not block forever
      // (review MD-8 Ö18).
      send = await ready.future.timeout(const Duration(seconds: 5));
    } catch (_) {
      isolate.kill(priority: Isolate.immediate);
      await first.cancel();
      await rest.close();
      receive.close();
      rethrow;
    }
    final AnalysisWorker w = AnalysisWorker._(isolate, send, rest.stream);
    w._cleanup = () async {
      await first.cancel();
      await rest.close();
      receive.close();
    };
    return w;
  }

  final Isolate _isolate;
  final SendPort _send;
  final Stream<dynamic> _receive;
  late final StreamSubscription<dynamic> _sub;
  Future<void> Function()? _cleanup;
  Completer<FrameObservation?>? _pending;
  bool _closed = false;

  bool get isBusy => _pending != null;

  /// The worker stopped (closed or the isolate died); [analyze] returns
  /// null from now on.
  bool get isClosed => _closed;

  /// Analyses one frame (the pixels are copied into a transferable buffer).
  /// Returns null when the worker is busy or closed.
  Future<FrameObservation?>? analyze(GrayImage img) {
    if (_closed || _pending != null) {
      return null;
    }
    final Uint8List packed = Uint8List(img.width * img.height);
    for (int y = 0; y < img.height; y++) {
      packed.setRange(y * img.width, (y + 1) * img.width, img.data,
          y * img.stride);
    }
    final Completer<FrameObservation?> c = Completer<FrameObservation?>();
    _pending = c;
    _send.send(_Frame(img.width, img.height,
        TransferableTypedData.fromList(<Uint8List>[packed])));
    return c.future;
  }

  void _onMessage(dynamic m) {
    if (m == null || m is List) {
      // onExit (null) or onError ([error, stack]): the isolate is gone or
      // broken. A failed analysis is sent as the string 'none' instead.
      _closed = true;
      _pending?.complete(null);
      _pending = null;
      return;
    }
    final Completer<FrameObservation?>? c = _pending;
    _pending = null;
    if (c == null) {
      return;
    }
    if (m is Map<int, MarkerPose>) {
      c.complete(m);
    } else {
      c.complete(null);
    }
  }

  Future<void> close() async {
    if (_closed) {
      return;
    }
    _closed = true;
    _pending?.complete(null);
    _pending = null;
    _isolate.kill(priority: Isolate.immediate);
    await _sub.cancel();
    await _cleanup?.call();
  }
}

class _Init {
  const _Init(this.reply, this.intrinsics, this.sizes);

  final SendPort reply;
  final CameraIntrinsics intrinsics;
  final MarkerSizes sizes;
}

class _Frame {
  const _Frame(this.width, this.height, this.pixels);

  final int width;
  final int height;
  final TransferableTypedData pixels;
}

void _main(_Init init) {
  final ReceivePort inbox = ReceivePort();
  init.reply.send(inbox.sendPort);
  final FrameAnalyzer analyzer =
      FrameAnalyzer(intrinsics: init.intrinsics, sizes: init.sizes);
  inbox.listen((dynamic m) {
    if (m is _Frame) {
      try {
        final Uint8List data = m.pixels.materialize().asUint8List();
        init.reply.send(analyzer.analyze(GrayImage(m.width, m.height, data)));
      } catch (_) {
        init.reply.send('none');
      }
    }
  });
}

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../../core/robot_config.dart';
import '../../data/robot/address_store.dart';
import '../../data/robot/robot_connection.dart';
import '../../data/robot/robot_messages.dart';
import '../../data/robot/robot_protocol.dart';
import '../../domain/link/clock_sync.dart';
import '../../domain/link/link_monitor.dart';

/// Owns the robot link: connects, reconnects, pings, parses frames and
/// exposes the current link state to the UI (MD-3).
///
/// Time comes from `package:clock`, so tests can control it with fake_async.
class RobotLinkController extends ChangeNotifier {
  RobotLinkController({
    RobotConnector? connector,
    AddressStore? store,
    LinkMonitor? monitor,
    ClockSync? clockSync,
    DateTime Function()? now,
    RobotProtocol protocol = const JsonRobotProtocol(),
  })  : _connector = connector ?? connectWebSocket,
        _protocol = protocol,
        _now = now ?? (() => clock.now()),
        _store = store ?? const SharedPreferencesAddressStore(),
        monitor = monitor ?? LinkMonitor(),
        clockSync = clockSync ?? ClockSync();

  final RobotConnector _connector;
  final RobotProtocol _protocol;

  /// Time source; `package:clock` by default. Widget tests pass the test
  /// binding's clock, which follows `tester.pump`.
  final DateTime Function() _now;
  final AddressStore _store;
  final LinkMonitor monitor;
  final ClockSync clockSync;

  /// Saved robot endpoint (`ws://host:port/path`), or empty when the user has
  /// not entered one yet. There is no default (ADR-008).
  String addressText = '';

  /// True when a valid endpoint has been saved.
  bool get hasEndpoint => parseRobotAddress(addressText) != null;
  Uri? _address;

  LinkStatus _status = LinkStatus.disconnected;
  HelloMessage? _hello;
  TelemetryMessage? _lastTelemetry;
  RobotEventMessage? _lastEvent;
  String? _errorText;

  bool _wanted = false;
  bool _disposed = false;
  int _generation = 0;
  RobotConnection? _connection;
  StreamSubscription<String>? _subscription;
  Timer? _tickTimer;
  Timer? _pingTimer;
  Timer? _retryTimer;

  LinkStatus get status => _status;

  /// Current time on the controller's clock (follows fake time in tests).
  DateTime get now => _now();
  HelloMessage? get hello => _hello;
  TelemetryMessage? get lastTelemetry => _lastTelemetry;
  RobotEventMessage? get lastEvent => _lastEvent;
  String? get errorText => _errorText;
  Uri? get address => _address;

  /// True while the user wants a connection (between connect and disconnect).
  bool get isActive => _wanted;

  /// Telemetry rate over the last 10 s, or null before two messages.
  double? get rateHz => monitor.rateHzAt(_now());

  /// Loads the endpoint saved in the settings into [addressText].
  Future<void> loadSavedAddress() async {
    final String? saved = await _store.load();
    final Uri? uri = saved == null ? null : parseRobotAddress(saved);
    if (uri != null && addressText.isEmpty && !_wanted && !_disposed) {
      addressText = uri.toString();
      notifyListeners();
    }
  }

  /// Saves a new endpoint from the settings screen. Returns false (and sets
  /// [errorText]) when it is not valid. Not allowed while connected.
  bool setAddress(String input) {
    if (_wanted) {
      return false;
    }
    final Uri? uri = parseRobotAddress(input);
    if (uri == null) {
      _errorText = _invalidAddress;
      notifyListeners();
      return false;
    }
    addressText = uri.toString();
    _errorText = null;
    unawaited(_store.save(addressText));
    notifyListeners();
    return true;
  }

  static const String _invalidAddress =
      'Geçersiz bağlantı ayarı. Adres ve port gerekli, ör. 10.0.0.5:9000/yol';

  /// Starts connecting to [input]. Returns false when the address is invalid.
  bool connect(String input) {
    final Uri? uri = parseRobotAddress(input);
    if (uri == null) {
      _errorText = _invalidAddress;
      notifyListeners();
      return false;
    }
    _address = uri;
    addressText = uri.toString();
    _errorText = null;
    if (!_wanted) {
      // New session started by the user: forget the previous one.
      monitor.startSession(_now());
      clockSync.reset();
      _hello = null;
      _lastTelemetry = null;
      _lastEvent = null;
    }
    _wanted = true;
    unawaited(_store.save(addressText));
    _tickTimer ??= Timer.periodic(RobotConfig.statusTick, (_) => _evaluate());
    _pingTimer ??= Timer.periodic(RobotConfig.pingInterval, (_) => _sendPing());
    _open();
    return true;
  }

  /// Stops the link and does not reconnect.
  Future<void> disconnect() async {
    _wanted = false;
    _generation++;
    _cancelTimers();
    _setStatus(LinkStatus.disconnected);
    await _closeConnection();
  }

  void _open() {
    final int generation = ++_generation;
    unawaited(_closeConnection());
    if (_status == LinkStatus.disconnected) {
      _setStatus(LinkStatus.connecting);
    }
    _connector(_address!).then((RobotConnection connection) {
      if (_disposed || !_wanted || generation != _generation) {
        unawaited(connection.close());
        return;
      }
      _connection = connection;
      monitor.onConnected(_now());
      _errorText = null;
      _subscription = connection.incoming.listen(
        _onFrame,
        onDone: () => _onClosed(generation),
        onError: (Object _) => _onClosed(generation),
        cancelOnError: true,
      );
      _sendPing();
      _evaluate();
      notifyListeners();
    }, onError: (Object _) {
      if (_disposed || !_wanted || generation != _generation) {
        return;
      }
      _errorText = 'Robota ulaşılamadı. Wi-Fi ağını ve adresi kontrol edin.';
      _evaluate();
      notifyListeners();
      _scheduleRetry(generation);
    });
  }

  void _onClosed(int generation) {
    if (generation != _generation) {
      return;
    }
    _connection = null;
    _subscription = null;
    if (_wanted && !_disposed) {
      _evaluate();
      _scheduleRetry(generation);
    }
  }

  void _scheduleRetry(int generation) {
    _retryTimer?.cancel();
    _retryTimer = Timer(RobotConfig.reconnectDelay, () {
      if (_wanted && !_disposed && generation == _generation) {
        _open();
      }
    });
  }

  void _onFrame(String raw) {
    final DateTime now = _now();
    final RobotMessage message;
    try {
      message = _protocol.decode(raw);
    } on ProtocolException {
      monitor.onMalformed();
      notifyListeners();
      return;
    }
    switch (message) {
      case final HelloMessage hello:
        if (_hello != null && _hello!.robotId != hello.robotId) {
          clockSync.reset();
        }
        _hello = hello;
      case final TelemetryMessage telemetry:
        final int? previousSeq = _lastTelemetry?.seq;
        if (previousSeq != null && telemetry.seq <= previousSeq) {
          // seq went backwards: the robot restarted, its clock too.
          clockSync.reset();
        }
        monitor.onTelemetry(telemetry.seq, now);
        _lastTelemetry = telemetry;
      case final RobotEventMessage event:
        _lastEvent = event;
      case final PongMessage pong:
        final int? robotMs = pong.robotTimeMs;
        if (robotMs != null) {
          clockSync.addSample(
            sentMs: pong.echoMs,
            receivedMs: now.millisecondsSinceEpoch,
            robotMs: robotMs,
          );
        }
      case UnknownMessage():
        break;
    }
    _evaluate();
    notifyListeners();
  }

  void _sendPing() {
    final RobotConnection? connection = _connection;
    if (connection == null) {
      return;
    }
    try {
      connection.sendText(_protocol.encodePing(_now().millisecondsSinceEpoch));
    } catch (_) {
      // A broken socket is detected by the stream closing.
    }
  }

  void _evaluate() {
    if (!_wanted) {
      _setStatus(LinkStatus.disconnected);
      return;
    }
    final DateTime now = _now();
    final LinkStatus next =
        (_connection == null && monitor.lastTelemetryAt == null)
            ? LinkStatus.connecting
            : monitor.statusAt(now);
    _setStatus(next);
    final Duration? silence = monitor.connectionSilenceAt(now);
    if (_connection != null && silence != null && silence > monitor.lostAfter) {
      // Socket is open but the robot is silent: open a fresh connection.
      _open();
    }
  }

  void _setStatus(LinkStatus next) {
    if (next != _status) {
      _status = next;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  Future<void> _closeConnection() async {
    final StreamSubscription<String>? subscription = _subscription;
    final RobotConnection? connection = _connection;
    _subscription = null;
    _connection = null;
    // Start closing the socket right away; do not wait for the subscription
    // to finish cancelling first.
    final Future<void>? closing = connection?.close();
    final Future<void>? cancelling = subscription?.cancel();
    try {
      await closing;
      await cancelling;
    } catch (_) {
      // Already closed.
    }
  }

  void _cancelTimers() {
    _tickTimer?.cancel();
    _pingTimer?.cancel();
    _retryTimer?.cancel();
    _tickTimer = null;
    _pingTimer = null;
    _retryTimer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _wanted = false;
    _generation++;
    _cancelTimers();
    unawaited(_closeConnection());
    super.dispose();
  }
}

import 'dart:async';

import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while a test runs (s4-live-test.md "Ekran test
/// boyunca kapanmaz"). Behind an interface so widget tests use a fake.
abstract interface class ScreenAwake {
  void enable();

  void disable();
}

/// Uses `wakelock_plus`. Errors (e.g. no platform plugin in tests) are
/// ignored: a dimmed screen must never stop the test itself.
class WakelockScreenAwake implements ScreenAwake {
  const WakelockScreenAwake();

  @override
  void enable() => _safely(WakelockPlus.enable);

  @override
  void disable() => _safely(WakelockPlus.disable);

  static void _safely(Future<void> Function() call) {
    try {
      unawaited(call().catchError((Object _) {}));
    } catch (_) {
      // Plugin not available.
    }
  }
}

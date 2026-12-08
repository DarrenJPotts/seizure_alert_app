import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while any reason holds it: the SOS countdown, or an
/// active SOS whose bystander steps must stay readable. Without this the
/// phone locks after its normal timeout and a bystander cannot get back in.
class ScreenAwake {
  ScreenAwake._();

  static final Set<String> _reasons = <String>{};

  /// Replaced in tests, where there is no platform plugin.
  @visibleForTesting
  static Future<void> Function(bool on) toggle = (bool on) =>
      WakelockPlus.toggle(enable: on);

  static bool get isHeld => _reasons.isNotEmpty;

  /// Forgets every hold without touching the platform.
  @visibleForTesting
  static void reset() => _reasons.clear();

  static void hold(String reason) {
    final bool was = isHeld;
    _reasons.add(reason);
    if (!was) _apply(true);
  }

  static void release(String reason) {
    if (!_reasons.remove(reason)) return;
    if (!isHeld) _apply(false);
  }

  static void _apply(bool on) {
    try {
      unawaited(
        toggle(on).catchError((Object e) {
          debugPrint('[ScreenAwake] Could not set wakelock: $e');
        }),
      );
    } catch (e) {
      debugPrint('[ScreenAwake] Could not set wakelock: $e');
    }
  }
}

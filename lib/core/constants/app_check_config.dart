import 'package:flutter/foundation.dart';

abstract final class AppCheckConfig {
  static const _configuredToken = String.fromEnvironment(
    'FIREBASE_APP_CHECK_DEBUG_TOKEN',
  );

  /// Debug credentials are never supplied to release/profile providers.
  static const String? debugToken = kDebugMode && _configuredToken != ''
      ? _configuredToken
      : null;
}

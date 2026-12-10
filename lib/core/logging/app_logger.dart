import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

enum LogLevel { debug, info, warning, error }

/// Central logger. Never log amounts, account names, emails, tokens or
/// user-entered text. In release builds only warnings and errors are kept,
/// and error details are reduced to their runtime type.
abstract final class AppLogger {
  static void debug(String message) => _log(LogLevel.debug, message);
  static void info(String message) => _log(LogLevel.info, message);
  static void warning(String message) => _log(LogLevel.warning, message);

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (kReleaseMode) {
      _log(LogLevel.error, '$message (${error?.runtimeType ?? 'unknown'})');
    } else {
      developer.log(message, name: 'finan', level: 1000, error: error, stackTrace: stackTrace);
    }
  }

  static void _log(LogLevel level, String message) {
    if (kReleaseMode && level.index < LogLevel.warning.index) return;
    developer.log(message, name: 'finan', level: 300 + level.index * 300);
  }
}

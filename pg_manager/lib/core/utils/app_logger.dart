import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

abstract final class AppLogger {
  static void info(String message, {String tag = 'PGManager'}) {
    if (kDebugMode) {
      developer.log(message, name: tag, level: 800);
    }
  }

  static void warning(String message, {String tag = 'PGManager'}) {
    if (kDebugMode) {
      developer.log('WARNING: $message', name: tag, level: 900);
    }
  }

  static void error(
    String message, {
    String tag = 'PGManager',
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (kDebugMode) {
      developer.log(
        'ERROR: $message',
        name: tag,
        level: 1000,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
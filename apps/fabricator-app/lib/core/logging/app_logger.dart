import 'dart:convert';

import 'package:app/core/logging/log_metadata.dart';
import 'package:app/core/logging/log_redactor.dart';
import 'package:flutter/foundation.dart';

enum AppLogLevel { debug, info, warn, error }

abstract class AppLogger {
  void debug(
    String event, {
    String? message,
    LogMetadata metadata = const LogMetadata(),
    Object? error,
    StackTrace? stackTrace,
  });

  void info(
    String event, {
    String? message,
    LogMetadata metadata = const LogMetadata(),
    Object? error,
    StackTrace? stackTrace,
  });

  void warn(
    String event, {
    String? message,
    LogMetadata metadata = const LogMetadata(),
    Object? error,
    StackTrace? stackTrace,
  });

  void error(
    String event, {
    String? message,
    LogMetadata metadata = const LogMetadata(),
    Object? error,
    StackTrace? stackTrace,
  });
}

class FabricatorAppLogger implements AppLogger {
  FabricatorAppLogger._();

  static final FabricatorAppLogger instance = FabricatorAppLogger._();

  @override
  void debug(
    String event, {
    String? message,
    LogMetadata metadata = const LogMetadata(),
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      AppLogLevel.debug,
      event,
      message: message,
      metadata: metadata,
      error: error,
      stackTrace: stackTrace,
    );
  }

  @override
  void info(
    String event, {
    String? message,
    LogMetadata metadata = const LogMetadata(),
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      AppLogLevel.info,
      event,
      message: message,
      metadata: metadata,
      error: error,
      stackTrace: stackTrace,
    );
  }

  @override
  void warn(
    String event, {
    String? message,
    LogMetadata metadata = const LogMetadata(),
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      AppLogLevel.warn,
      event,
      message: message,
      metadata: metadata,
      error: error,
      stackTrace: stackTrace,
    );
  }

  @override
  void error(
    String event, {
    String? message,
    LogMetadata metadata = const LogMetadata(),
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      AppLogLevel.error,
      event,
      message: message,
      metadata: metadata,
      error: error,
      stackTrace: stackTrace,
    );
  }

  void _log(
    AppLogLevel level,
    String event, {
    String? message,
    LogMetadata metadata = const LogMetadata(),
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (level == AppLogLevel.debug && !kDebugMode) {
      return;
    }

    final payload = <String, Object?>{
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'app': 'fabricator-app',
      'level': level.name,
      'event': event,
      if (message != null && message.trim().isNotEmpty) 'message': message.trim(),
      'metadata': LogRedactor.redactMap(metadata.toMap()),
      if (error != null) 'error': LogRedactor.redactValue('error', '$error'),
      if (stackTrace != null) 'stackTrace': '$stackTrace',
    };

    debugPrint('[FabricatorLog] ${jsonEncode(payload)}');
  }
}

import 'package:flutter/foundation.dart';

import 'security_utils.dart';

/// Logger for error monitoring SDK
class MonitoringLogger {
  final String appName;
  final bool isDebugMode = kDebugMode;

  late int _logLevel;

  MonitoringLogger({required this.appName}) {
    _logLevel = isDebugMode ? 0 : 1; // 0=debug, 1=info, 2=warn, 3=error
  }

  /// Log debug message
  void debug(String message, {Map<String, dynamic>? data}) {
    if (_logLevel > 0) return;
    _log('DEBUG', message, data);
  }

  /// Log info message
  void info(String message, {Map<String, dynamic>? data}) {
    if (_logLevel > 1) return;
    _log('INFO', message, data);
  }

  /// Log warning message
  void warning(String message, {dynamic error, Map<String, dynamic>? data}) {
    if (_logLevel > 2) return;
    _logWithError('WARN', message, error, null, data);
  }

  /// Log error message
  void error(
    String message, {
    dynamic error,
    StackTrace? stackTrace,
    Map<String, dynamic>? data,
  }) {
    if (_logLevel > 3) return;
    _logWithError('ERROR', message, error, stackTrace, data);
  }

  /// Internal log function
  void _log(String level, String message, Map<String, dynamic>? data) {
    final timestamp = DateTime.now().toIso8601String();
    final logMessage = '[$timestamp] [$level] [$appName] $message';

    if (kDebugMode) {
      debugPrint(logMessage);
      if (data != null && data.isNotEmpty) {
        final safeData = SecurityUtils.redactValue(data);
        debugPrint('  Data: $safeData');
      }
    }
  }

  /// Internal log function with error
  void _logWithError(
    String level,
    String message,
    dynamic error,
    StackTrace? stackTrace,
    Map<String, dynamic>? data,
  ) {
    final timestamp = DateTime.now().toIso8601String();
    final logMessage = '[$timestamp] [$level] [$appName] $message';

    if (kDebugMode) {
      debugPrint(logMessage);
      if (error != null) {
        final safeError = SecurityUtils.redactString(error.toString());
        debugPrint('  Error: $safeError');
      }
      if (stackTrace != null) {
        final safeStack = SecurityUtils.redactString(stackTrace.toString());
        debugPrint('  StackTrace: $safeStack');
      }
      if (data != null && data.isNotEmpty) {
        final safeData = SecurityUtils.redactValue(data);
        debugPrint('  Data: $safeData');
      }
    }
  }
}

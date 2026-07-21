import 'dart:convert';
import 'dart:math';

import 'package:app/core/logging/log_metadata.dart';
import 'package:app/core/logging/log_redactor.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:logger/logger.dart';

class FabricatorLogger {
  const FabricatorLogger._();

  static String? _activeTraceId;
  static void Function(String line)? testListener;
  static final Logger _logger = Logger(
    level: kDebugMode ? Level.trace : Level.info,
    printer: _FabricatorLogPrinter(),
  );

  static String traceId([String prefix = 'fab']) {
    final millis = DateTime.now().millisecondsSinceEpoch;
    final nonce = Random().nextInt(0xFFFF).toRadixString(16).padLeft(4, '0');
    return '$prefix-$millis-$nonce';
  }

  static String ensureTraceId([String prefix = 'fab']) {
    return _activeTraceId ??= traceId(prefix);
  }

  static String? get activeTraceId => _activeTraceId;

  static void activateTrace(String traceId) {
    final normalized = traceId.trim();
    if (normalized.isNotEmpty) {
      _activeTraceId = normalized;
    }
  }

  static void clearTrace() {
    _activeTraceId = null;
  }

  static String? traceIdFromFields(Map<String, Object?> fields) {
    final value = fields['traceId']?.toString().trim();
    return value == null || value.isEmpty ? null : value;
  }

  static Map<String, Object?> withTrace(Map<String, Object?> fields) {
    final traceId = traceIdFromFields(fields) ?? _activeTraceId;
    return <String, Object?>{
      if (traceId != null && traceId.isNotEmpty) 'traceId': traceId,
      ...fields,
    };
  }

  static void debug(
    String event,
    Map<String, Object?> fields, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(Level.debug, event, fields, error: error, stackTrace: stackTrace);
  }

  static void info(
    String event,
    Map<String, Object?> fields, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(Level.info, event, fields, error: error, stackTrace: stackTrace);
  }

  static void warning(
    String event,
    Map<String, Object?> fields, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(Level.warning, event, fields, error: error, stackTrace: stackTrace);
  }

  static void error(
    String event,
    Map<String, Object?> fields, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(Level.error, event, fields, error: error, stackTrace: stackTrace);
  }

  static void dev(
    String message, {
    String event = 'debug_log',
    Map<String, Object?> fields = const <String, Object?>{},
    StackTrace? stackTrace,
  }) {
    debug(event, <String, Object?>{
      ...fields,
      'message': LogRedactor.redactValue('message', message),
    }, stackTrace: stackTrace);
  }

  static void uiAction(String action, Map<String, Object?> fields) {
    info('ui_action', <String, Object?>{'action': action, ...fields});
  }

  static void httpRequestStart({
    required String feature,
    required String route,
    required String endpoint,
    String method = 'callable',
    String? uid,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    info('http_request_start', {
      'feature': feature,
      'route': route,
      'endpoint': endpoint,
      'url': _normalizeUrl(method: method, endpoint: endpoint),
      'method': method,
      'uid': uid,
      'traceId': traceId,
      ...fields,
    });
  }

  static void httpResponseSuccess({
    required String feature,
    required String route,
    required String endpoint,
    required int durationMs,
    String method = 'callable',
    String? uid,
    String? traceId,
    int? statusCode,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    info('http_response_success', {
      'feature': feature,
      'route': route,
      'endpoint': endpoint,
      'url': _normalizeUrl(method: method, endpoint: endpoint),
      'method': method,
      'uid': uid,
      'traceId': traceId,
      'durationMs': durationMs,
      'statusCode': statusCode ?? 200,
      ...fields,
    });
  }

  static void httpResponseError({
    required String feature,
    required String route,
    required String endpoint,
    required int durationMs,
    required Object error,
    String method = 'callable',
    String? uid,
    String? traceId,
    String? errorCode,
    Map<String, Object?> fields = const <String, Object?>{},
    StackTrace? stackTrace,
  }) {
    FabricatorLogger.error(
      'http_response_error',
      {
        'feature': feature,
        'route': route,
        'endpoint': endpoint,
        'url': _normalizeUrl(method: method, endpoint: endpoint),
        'method': method,
        'uid': uid,
        'traceId': traceId,
        'durationMs': durationMs,
        'errorType': error.runtimeType.toString(),
        'errorCode': errorCode,
        ...fields,
      },
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void repositoryLoadStart({
    required String feature,
    required String route,
    required String operation,
    String? uid,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    info('repository_load_start', {
      'feature': feature,
      'route': route,
      'operation': operation,
      'uid': uid,
      'traceId': traceId,
      ...fields,
    });
  }

  static void repositoryLoadSuccess({
    required String feature,
    required String route,
    required String operation,
    required int durationMs,
    String? uid,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    info('repository_load_success', {
      'feature': feature,
      'route': route,
      'operation': operation,
      'uid': uid,
      'traceId': traceId,
      'durationMs': durationMs,
      ...fields,
    });
  }

  static void repositoryLoadError({
    required String feature,
    required String route,
    required String operation,
    required int durationMs,
    required Object error,
    String? uid,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
    StackTrace? stackTrace,
  }) {
    FabricatorLogger.error(
      'repository_load_error',
      {
        'feature': feature,
        'route': route,
        'operation': operation,
        'uid': uid,
        'traceId': traceId,
        'durationMs': durationMs,
        'errorType': error.runtimeType.toString(),
        ...fields,
      },
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void repositoryWriteStart({
    required String feature,
    required String route,
    required String operation,
    String? uid,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    info('repository_write_start', {
      'feature': feature,
      'route': route,
      'operation': operation,
      'uid': uid,
      'traceId': traceId,
      ...fields,
    });
  }

  static void repositoryWriteSuccess({
    required String feature,
    required String route,
    required String operation,
    required int durationMs,
    String? uid,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    info('repository_write_success', {
      'feature': feature,
      'route': route,
      'operation': operation,
      'uid': uid,
      'traceId': traceId,
      'durationMs': durationMs,
      ...fields,
    });
  }

  static void repositoryWriteError({
    required String feature,
    required String route,
    required String operation,
    required int durationMs,
    required Object error,
    String? uid,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
    StackTrace? stackTrace,
  }) {
    FabricatorLogger.error(
      'repository_write_error',
      {
        'feature': feature,
        'route': route,
        'operation': operation,
        'uid': uid,
        'traceId': traceId,
        'durationMs': durationMs,
        'errorType': error.runtimeType.toString(),
        ...fields,
      },
      error: error,
      stackTrace: stackTrace,
    );
  }

  static String redactPhone(String? value) {
    return LogRedactor.maskPhone(value ?? '');
  }

  static String redactToken(String? value) {
    return LogRedactor.redactToken(value ?? '');
  }

  static String redactOtp(String? value) {
    return LogRedactor.redactOtp(value ?? '');
  }

  static String redactUid(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return '';
    final visible = raw.length < 5 ? 1 : 4;
    return '***${raw.substring(raw.length - visible)}';
  }

  static Map<String, String> redactHeaders(Map<String, String> headers) {
    return LogRedactor.redactHeaders(headers);
  }

  static String redactEmail(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return '';
    final at = raw.indexOf('@');
    if (at <= 1) return '***';
    return '${raw.substring(0, 1)}***${raw.substring(at)}';
  }

  static Map<String, Object?> safeFields(Map<String, Object?> fields) {
    return LogRedactor.redactMap(fields);
  }

  static void _log(
    Level level,
    String event,
    Map<String, Object?> fields, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final metadata = _metadataFromFields(withTrace(fields));
    final payload = <String, Object?>{
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'app': 'fabricator-app',
      'level': _levelName(level),
      'event': event,
      'metadata': LogRedactor.redactMap(metadata.toMap()),
      if (error != null) 'errorType': error.runtimeType.toString(),
      if (error is FirebaseException) 'errorCode': error.code,
      if (stackTrace != null) 'hasStackTrace': true,
    };

    final line = '[FabricatorLog] ${jsonEncode(payload)}';
    testListener?.call(line);
    _logger.log(level, payload);
  }

  static LogMetadata _metadataFromFields(Map<String, Object?> fields) {
    final mutable = Map<String, Object?>.from(fields);
    final traceId = _takeString(mutable, 'traceId') ?? _activeTraceId;
    if (traceId != null && traceId.isNotEmpty) {
      activateTrace(traceId);
    }
    final feature = _takeString(mutable, 'feature');
    final route = _takeString(mutable, 'route') ?? _takeString(mutable, 'path');
    final rawUid = _takeString(mutable, 'uid');
    final uid = rawUid == null ? null : redactUid(rawUid);
    final durationMs = _takeInt(mutable, 'durationMs');
    final message = _takeString(mutable, 'message');
    final metadataValues = <String, Object?>{...safeFields(mutable)};
    if (message != null) {
      metadataValues['message'] = message;
    }
    return LogMetadata(
      feature: feature,
      route: route,
      uid: uid,
      traceId: traceId,
      durationMs: durationMs,
      values: metadataValues,
    );
  }

  static String? _takeString(Map<String, Object?> fields, String key) {
    final value = fields.remove(key)?.toString().trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  static int? _takeInt(Map<String, Object?> fields, String key) {
    final value = fields.remove(key);
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '');
  }

  static String _normalizeUrl({
    required String method,
    required String endpoint,
  }) {
    if (endpoint.contains('://')) {
      return endpoint;
    }
    if (method == 'callable') {
      return 'callable://$endpoint';
    }
    return endpoint;
  }

  static String _levelName(Level level) {
    if (level == Level.trace || level == Level.debug) {
      return 'debug';
    }
    if (level == Level.info) {
      return 'info';
    }
    if (level == Level.warning) {
      return 'warn';
    }
    if (level == Level.error || level == Level.fatal) {
      return 'error';
    }
    if (level == Level.all) {
      return 'all';
    }
    return 'off';
  }
}

class _FabricatorLogPrinter extends LogPrinter {
  static const String _reset = '\x1B[0m';

  @override
  List<String> log(LogEvent event) {
    final payload = _payloadFor(event);
    final encoded = jsonEncode(payload);
    final badge = _badgeFor(event.level);
    final color = _colorFor(event.level);
    return <String>['$color$fabricatorPrefix$badge $encoded$_reset'];
  }

  Map<String, Object?> _payloadFor(LogEvent event) {
    final message = event.message;
    if (message is Map<String, Object?>) {
      return message;
    }
    if (message is Map) {
      return Map<String, Object?>.from(message);
    }
    return <String, Object?>{
      'timestamp': event.time.toUtc().toIso8601String(),
      'app': 'fabricator-app',
      'level': FabricatorLogger._levelName(event.level),
      'event': 'log',
      'metadata': <String, Object?>{
        'message': LogRedactor.redactValue('message', '$message'),
      },
      if (event.error != null)
        'error': LogRedactor.redactValue('error', '${event.error}'),
      if (event.stackTrace != null) 'stackTrace': '${event.stackTrace}',
    };
  }

  String _badgeFor(Level level) {
    if (level == Level.trace || level == Level.debug) {
      return '[DEBUG]';
    }
    if (level == Level.info) {
      return '[INFO ]';
    }
    if (level == Level.warning) {
      return '[WARN ]';
    }
    if (level == Level.error) {
      return '[ERROR]';
    }
    if (level == Level.fatal) {
      return '[FATAL]';
    }
    if (level == Level.all) {
      return '[ALL  ]';
    }
    return '[OFF  ]';
  }

  String _colorFor(Level level) {
    if (level == Level.trace || level == Level.debug) {
      return '\x1B[36m';
    }
    if (level == Level.info) {
      return '\x1B[32m';
    }
    if (level == Level.warning) {
      return '\x1B[33m';
    }
    if (level == Level.error || level == Level.fatal) {
      return '\x1B[31m';
    }
    if (level == Level.all) {
      return '\x1B[37m';
    }
    return '\x1B[90m';
  }
}

const String fabricatorPrefix = '[FabricatorLog]';

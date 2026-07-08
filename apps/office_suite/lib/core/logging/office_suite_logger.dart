import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:office_suite/core/logging/log_metadata.dart';
import 'package:office_suite/core/logging/log_redactor.dart';

class OfficeSuiteLogger {
  const OfficeSuiteLogger._();

  static const String homeRoute = '__home__';
  static const String navigationFeature = 'navigation';

  static String? _activeTraceId;
  static void Function(String line)? testListener;

  static final Logger _logger = Logger(
    level: kDebugMode ? Level.trace : Level.info,
    printer: _OfficeSuiteLogPrinter(),
  );

  static String traceId([String prefix = 'office']) {
    final millis = DateTime.now().millisecondsSinceEpoch;
    final nonce = Random().nextInt(0xFFFF).toRadixString(16).padLeft(4, '0');
    return '$prefix-$millis-$nonce';
  }

  static String ensureTraceId([String prefix = 'office']) {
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

  static Map<String, Object?> withTrace(Map<String, Object?> fields) {
    final traceId = _traceIdFromFields(fields) ?? _activeTraceId;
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

  static void uiAction(
    String action, {
    String? feature,
    String? route,
    String? uid,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    info('ui_action', <String, Object?>{
      'action': action,
      ..._optionalField('feature', feature),
      ..._optionalField('route', route),
      ..._optionalField('uid', uid),
      ..._optionalField('traceId', traceId),
      ...fields,
    });
  }

  static void routeEvent(
    String event, {
    required String fromRoute,
    required String toRoute,
    required String role,
    String? uid,
    String? reason,
    String? traceId,
    Level level = Level.info,
  }) {
    final normalizedFromRoute = _normalizeRouteName(fromRoute);
    final normalizedToRoute = _normalizeRouteName(toRoute);
    final normalizedRole = role.trim();
    final resolvedTraceId =
        _normalizeTraceId(traceId) ??
        (event == 'route_navigate_start'
            ? traceIdForFlow('route')
            : ensureTraceId('route'));
    activateTrace(resolvedTraceId);

    _log(level, event, <String, Object?>{
      'feature': navigationFeature,
      'route': _primaryRouteForEvent(
        event,
        fromRoute: normalizedFromRoute,
        toRoute: normalizedToRoute,
      ),
      'fromRoute': normalizedFromRoute,
      'toRoute': normalizedToRoute,
      'role': normalizedRole,
      if (uid != null && uid.trim().isNotEmpty) 'uid': uid.trim(),
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      'traceId': resolvedTraceId,
    });
  }

  static void nav(
    String message, {
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    _scopedDebugLog(
      scope: 'nav',
      feature: navigationFeature,
      message: message,
      traceId: traceId,
      fields: fields,
      level: Level.info,
    );
  }

  static void page(
    String message, {
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    _scopedDebugLog(
      scope: 'page',
      feature: 'page',
      message: message,
      traceId: traceId,
      fields: fields,
      level: Level.debug,
    );
  }

  static void firestore(
    String message, {
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    _scopedDebugLog(
      scope: 'firestore',
      feature: 'firestore',
      message: message,
      traceId: traceId,
      fields: fields,
      level: Level.info,
    );
  }

  static void http(
    String message, {
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    _scopedDebugLog(
      scope: 'http',
      feature: 'http',
      message: message,
      traceId: traceId,
      fields: fields,
      level: Level.info,
    );
  }

  static void auth(
    String message, {
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    _scopedDebugLog(
      scope: 'auth',
      feature: 'auth',
      message: message,
      traceId: traceId,
      fields: fields,
      level: Level.info,
    );
  }

  static void attendance(
    String message, {
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    _scopedDebugLog(
      scope: 'attendance',
      feature: 'attendance',
      message: message,
      traceId: traceId,
      fields: fields,
      level: Level.info,
    );
  }

  static void messaging(
    String message, {
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    _scopedDebugLog(
      scope: 'messaging',
      feature: 'messaging',
      message: message,
      traceId: traceId,
      fields: fields,
      level: Level.info,
    );
  }

  static void hr(
    String message, {
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    _scopedDebugLog(
      scope: 'hr',
      feature: 'hr',
      message: message,
      traceId: traceId,
      fields: fields,
      level: Level.info,
    );
  }

  static Map<String, String> redactHeaders(Map<String, String> headers) {
    return LogRedactor.redactHeaders(headers);
  }

  static String redactEmail(String? value) {
    return LogRedactor.redactEmail(value ?? '');
  }

  static String redactEmployeeId(String? value) {
    return LogRedactor.redactEmployeeId(value ?? '');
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

  static String redactUrl(String? value) {
    return LogRedactor.redactUrl(value ?? '');
  }

  static Map<String, Object?> safeFields(Map<String, Object?> fields) {
    return LogRedactor.redactMap(fields);
  }

  static void httpRequestStart({
    required String method,
    required String url,
    Map<String, String>? headers,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    info('http_request_start', <String, Object?>{
      'method': method,
      'url': url,
      ..._optionalField(
        'headers',
        headers == null ? null : redactHeaders(headers),
      ),
      ..._optionalField('traceId', traceId),
      ...fields,
    });
  }

  static void httpResponseSuccess({
    required String method,
    required String url,
    required int statusCode,
    int? durationMs,
    int? bodyLength,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    info('http_response_success', <String, Object?>{
      'method': method,
      'url': url,
      'statusCode': statusCode,
      ..._optionalField('durationMs', durationMs),
      ..._optionalField('bodyLength', bodyLength),
      ..._optionalField('traceId', traceId),
      ...fields,
    });
  }

  static void httpResponseError({
    required String method,
    required String url,
    Object? error,
    StackTrace? stackTrace,
    int? statusCode,
    int? durationMs,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    OfficeSuiteLogger.error(
      'http_response_error',
      <String, Object?>{
        'method': method,
        'url': url,
        ..._optionalField('statusCode', statusCode),
        ..._optionalField('durationMs', durationMs),
        ..._optionalField('traceId', traceId),
        ...fields,
      },
      error: error,
      stackTrace: stackTrace,
    );
  }

  static String traceIdForFlow([String prefix = 'office']) {
    final value = traceId(prefix);
    activateTrace(value);
    return value;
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
      'app': 'office-suite',
      'level': _levelName(level),
      'event': event,
      'metadata': LogRedactor.redactMap(metadata.toMap()),
      if (error != null) 'error': LogRedactor.redactValue('error', '$error'),
      if (stackTrace != null) 'stackTrace': '$stackTrace',
    };

    final line = '$officeSuitePrefix ${jsonEncode(payload)}';
    testListener?.call(line);
    _logger.log(level, payload, error: error, stackTrace: stackTrace);
  }

  static LogMetadata _metadataFromFields(Map<String, Object?> fields) {
    final mutable = Map<String, Object?>.from(fields);
    final traceId = _takeString(mutable, 'traceId') ?? _activeTraceId;
    if (traceId != null && traceId.isNotEmpty) {
      activateTrace(traceId);
    }
    return LogMetadata(
      feature: _takeString(mutable, 'feature'),
      route: _takeString(mutable, 'route') ?? _takeString(mutable, 'path'),
      uid: _takeString(mutable, 'uid'),
      traceId: traceId,
      durationMs: _takeInt(mutable, 'durationMs'),
      values: <String, Object?>{...safeFields(mutable)},
    );
  }

  static String? _traceIdFromFields(Map<String, Object?> fields) {
    return _normalizeTraceId(fields['traceId']);
  }

  static void _scopedDebugLog({
    required String scope,
    required String feature,
    required String message,
    String? traceId,
    required Map<String, Object?> fields,
    required Level level,
  }) {
    _log(level, 'debug_log', <String, Object?>{
      'scope': scope,
      'feature': feature,
      'message': message,
      ..._optionalField('traceId', traceId),
      ...fields,
    });
  }

  static Map<String, Object?> _optionalField(String key, Object? value) {
    if (value == null) {
      return const <String, Object?>{};
    }
    return <String, Object?>{key: value};
  }

  static String? _normalizeTraceId(Object? value) {
    final normalized = value?.toString().trim();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    return normalized;
  }

  static String _normalizeRouteName(String value) {
    final normalized = value.trim();
    return normalized.isEmpty ? homeRoute : normalized;
  }

  static String _primaryRouteForEvent(
    String event, {
    required String fromRoute,
    required String toRoute,
  }) {
    switch (event) {
      case 'route_navigate_start':
      case 'route_navigate_complete':
        return toRoute;
      case 'route_pop':
      case 'route_blocked':
        return fromRoute;
      default:
        return toRoute;
    }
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

class _OfficeSuiteLogPrinter extends LogPrinter {
  static const String _reset = '\x1B[0m';

  @override
  List<String> log(LogEvent event) {
    final payload = _payloadFor(event);
    final encoded = jsonEncode(payload);
    final badge = _badgeFor(event.level);
    final color = _colorFor(event.level);
    return <String>['$color$officeSuitePrefix$badge $encoded$_reset'];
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
      'app': 'office-suite',
      'level': OfficeSuiteLogger._levelName(event.level),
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
    if (level == Level.trace || level == Level.debug) return '[DEBUG]';
    if (level == Level.info) return '[INFO ]';
    if (level == Level.warning) return '[WARN ]';
    if (level == Level.error) return '[ERROR]';
    if (level == Level.fatal) return '[FATAL]';
    if (level == Level.all) return '[ALL  ]';
    return '[OFF  ]';
  }

  String _colorFor(Level level) {
    if (level == Level.trace || level == Level.debug) return '\x1B[36m';
    if (level == Level.info) return '\x1B[32m';
    if (level == Level.warning) return '\x1B[33m';
    if (level == Level.error || level == Level.fatal) return '\x1B[31m';
    if (level == Level.all) return '\x1B[37m';
    return '\x1B[90m';
  }
}

const String officeSuitePrefix = '[OfficeSuiteLog]';

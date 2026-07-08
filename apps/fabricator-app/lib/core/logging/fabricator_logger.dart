import 'dart:math';

import 'package:app/core/logging/app_logger.dart';
import 'package:app/core/logging/log_metadata.dart';
import 'package:app/core/logging/log_redactor.dart';

class FabricatorLogger {
  const FabricatorLogger._();

  static String? _activeTraceId;
  static final AppLogger _logger = FabricatorAppLogger.instance;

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

  static void debug(String event, Map<String, Object?> fields) {
    _logger.debug(event, metadata: _metadataFromFields(withTrace(fields)));
  }

  static void info(String event, Map<String, Object?> fields) {
    _logger.info(event, metadata: _metadataFromFields(withTrace(fields)));
  }

  static void warning(String event, Map<String, Object?> fields) {
    _logger.warn(event, metadata: _metadataFromFields(withTrace(fields)));
  }

  static void error(String event, Map<String, Object?> fields) {
    _logger.error(event, metadata: _metadataFromFields(withTrace(fields)));
  }

  static void uiAction(String action, Map<String, Object?> fields) {
    info('ui_action', <String, Object?>{'action': action, ...fields});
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

  static LogMetadata _metadataFromFields(Map<String, Object?> fields) {
    final mutable = Map<String, Object?>.from(fields);
    final traceId = _takeString(mutable, 'traceId') ?? _activeTraceId;
    if (traceId != null && traceId.isNotEmpty) {
      activateTrace(traceId);
    }
    final feature = _takeString(mutable, 'feature');
    final route = _takeString(mutable, 'route') ?? _takeString(mutable, 'path');
    final uid = _takeString(mutable, 'uid');
    final durationMs = _takeInt(mutable, 'durationMs');
    return LogMetadata(
      feature: feature,
      route: route,
      uid: uid,
      traceId: traceId,
      durationMs: durationMs,
      values: safeFields(mutable),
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
}

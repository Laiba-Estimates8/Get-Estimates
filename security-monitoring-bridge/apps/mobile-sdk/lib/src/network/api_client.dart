import 'package:dio/dio.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

import '../models/error_event.dart';
import '../utils/device_utils.dart';
import '../utils/logger.dart';
import '../utils/security_utils.dart';

/// API client for communicating with monitoring backend
class ApiClient {
  final String apiUrl;
  final String apiKey;
  final String appVersion;
  final DeviceUtils deviceUtils;
  final MonitoringLogger logger;

  late Dio _dio;

  ApiClient({
    required this.apiUrl,
    required this.apiKey,
    required this.appVersion,
    required this.deviceUtils,
    required this.logger,
  }) {
    _initializeDio();
  }

  /// Initialize Dio with configuration
  void _initializeDio() {
    final uri = Uri.tryParse(apiUrl);
    final isHttps = uri?.scheme.toLowerCase() == 'https';
    if (!logger.isDebugMode && !isHttps) {
      throw ArgumentError(
        'Monitoring API URL must use HTTPS outside debug builds.',
      );
    }

    _dio = Dio(
      BaseOptions(
        baseUrl: apiUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
        contentType: 'application/json',
      ),
    );

    // Add logging interceptor in debug mode
    if (logger.isDebugMode) {
      _dio.interceptors.add(
        LoggingInterceptor(logger: logger),
      );
    }
  }

  /// Report errors to backend
  Future<bool> reportErrors(List<ErrorEvent> errors) async {
    try {
      final deviceId = await deviceUtils.getDeviceId();
      final osVersion = await deviceUtils.getOsVersion();

      final payload = {
        'errors': errors.map((e) => e.toJson()).toList(),
        'timestamp': DateTime.now().toIso8601String(),
        'deviceId': deviceId,
        'appVersion': appVersion,
        'osVersion': osVersion,
      };

      // Generate signature
      final signature = _generateSignature(
        endpoint: '/api/v1/errors/report-batch',
        method: 'POST',
        body: jsonEncode(payload),
        timestamp: DateTime.now().millisecondsSinceEpoch.toString(),
        deviceId: deviceId,
      );

      final response = await _dio.post(
        '/api/v1/errors/report-batch',
        data: payload,
        options: Options(
          headers: {
            'Authorization': 'Bearer $apiKey',
            'X-Signature': signature['signature'],
            'X-Timestamp': signature['timestamp'],
            'X-Device-ID': deviceId,
            'X-App-Version': appVersion,
            'X-OS-Version': osVersion,
          },
        ),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        logger.info('Errors reported successfully',
            data: {'count': errors.length});
        return true;
      } else {
        logger.warning('Failed to report errors',
            data: {'statusCode': response.statusCode});
        return false;
      }
    } on DioException catch (e) {
      logger.error(
        'DioException while reporting errors',
        error: e,
        stackTrace: e.stackTrace,
      );
      return false;
    } catch (e, stackTrace) {
      logger.error('Failed to report errors', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Report single error
  Future<bool> reportError(ErrorEvent error) async {
    return reportErrors([error]);
  }

  /// Generate HMAC-SHA256 signature
  Map<String, String> _generateSignature({
    required String endpoint,
    required String method,
    required String body,
    required String timestamp,
    required String deviceId,
  }) {
    // Create message to sign
    final message = '$endpoint|$method|$body|$timestamp|$deviceId';

    // Generate HMAC-SHA256 signature
    final signature = Hmac(sha256, utf8.encode(apiKey))
        .convert(utf8.encode(message))
        .toString();

    return {
      'signature': signature,
      'timestamp': timestamp,
    };
  }

  /// Check backend health
  Future<bool> checkHealth() async {
    try {
      final response = await _dio.get('/health');
      return response.statusCode == 200;
    } on DioException catch (e) {
      logger.warning('Health check failed', error: e);
      return false;
    } catch (e) {
      logger.warning('Health check failed', error: e);
      return false;
    }
  }

  /// Get configuration from backend
  Future<Map<String, dynamic>?> getConfiguration() async {
    try {
      final response = await _dio.get(
        '/api/v1/config',
        options: Options(
          headers: {
            'Authorization': 'Bearer $apiKey',
          },
        ),
      );

      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } on DioException catch (e) {
      logger.warning('Failed to get configuration', error: e);
      return null;
    }
  }

  /// Close API client
  void close() {
    _dio.close();
  }
}

/// Logging interceptor for Dio
class LoggingInterceptor extends Interceptor {
  final MonitoringLogger logger;

  LoggingInterceptor({required this.logger});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    logger.debug(
      'HTTP Request',
      data: {
        'method': options.method,
        'url': options.uri,
        'headers': _sanitizeHeaders(options.headers),
      },
    );
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    logger.debug(
      'HTTP Response',
      data: {
        'statusCode': response.statusCode,
        'url': response.requestOptions.uri,
      },
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    logger.error(
      'HTTP Error',
      error: err,
      stackTrace: err.stackTrace,
    );
    handler.next(err);
  }

  Map<String, Object?> _sanitizeHeaders(Map<String, dynamic> headers) {
    final sanitized = <String, Object?>{};
    for (final entry in headers.entries) {
      final key = entry.key.toLowerCase();
      if (key == 'authorization' ||
          key == 'x-signature' ||
          key == 'x-device-id') {
        sanitized[entry.key] = '[REDACTED]';
        continue;
      }
      sanitized[entry.key] = SecurityUtils.redactValue(entry.value);
    }
    return sanitized;
  }
}

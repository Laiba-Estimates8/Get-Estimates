import 'dart:async';
import 'dart:convert';

import 'package:app/core/services/window_mesh_api_config.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:http/http.dart' as http;

/// POST /v1/windows/generate — returns CDN/API URL or path for GLB.
class WindowMeshApiClient {
  WindowMeshApiClient({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;

  /// Resolves server [model_url] or joins [model_path] with [WindowMeshApiConfig.baseUrl].
  static String resolvedModelSrc({
    required String? modelUrl,
    required String? modelPath,
  }) {
    final url = modelUrl?.trim() ?? '';
    if (url.isNotEmpty &&
        (url.startsWith('http://') || url.startsWith('https://'))) {
      return url;
    }
    final path = modelPath?.trim() ?? '';
    if (path.isEmpty) {
      throw StateError('No model_url or model_path from window mesh API');
    }
    return WindowMeshApiConfig.uri(path).toString();
  }

  Future<Map<String, dynamic>> generateWindowMesh({
    required double widthM,
    required double heightM,
    required String styleId,
  }) async {
    final uri = WindowMeshApiConfig.uri('/v1/windows/generate');
    final user = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    final uid = user?.uid ?? '';
    final body = jsonEncode({
      'width': widthM,
      'height': heightM,
      'style_id': styleId,
      'user_id': uid,
    });

    final token = await user?.getIdToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    // Add timeout to prevent hanging requests
    try {
      final res = await _http
          .post(uri, headers: headers, body: body)
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                throw TimeoutException('Window mesh API request timed out after 30 seconds'),
          );

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw WindowMeshApiException(res.statusCode, res.body);
      }

      final map = jsonDecode(res.body);
      if (map is! Map<String, dynamic>) {
        throw const FormatException('Invalid JSON from window mesh API');
      }

      // Validate required fields in response (Phase 4: Response Validation)
      final modelUrl = map['model_url'];
      final modelPath = map['model_path'];

      if ((modelUrl == null || (modelUrl is! String) || modelUrl.toString().isEmpty) &&
          (modelPath == null || (modelPath is! String) || modelPath.toString().isEmpty)) {
        throw FormatException(
          'Invalid window mesh API response: missing both model_url and model_path',
        );
      }

      if (modelUrl is String && modelUrl.isNotEmpty && !modelUrl.startsWith('https://')) {
        throw ArgumentError('model_url must use HTTPS protocol');
      }

      return map;
    } catch (error, stackTrace) {
      await ErrorMonitoringService().logError(
        'Window mesh generation failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        errorType: 'WindowMeshApiFailure',
        customData: {
          'styleId': styleId,
          'widthM': widthM,
          'heightM': heightM,
          'endpoint': uri.toString(),
        },
      );
      rethrow;
    }
  }

  void close() => _http.close();
}

class WindowMeshApiException implements Exception {
  WindowMeshApiException(this.statusCode, this.body);

  final int statusCode;
  final String body;

  @override
  String toString() => 'WindowMeshApiException($statusCode): $body';
}

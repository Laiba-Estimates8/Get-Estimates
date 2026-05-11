import 'dart:convert';

import 'package:app/core/services/window_mesh_api_config.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final body = jsonEncode({
      'width': widthM,
      'height': heightM,
      'style_id': styleId,
      'user_id': uid,
    });

    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    final res = await _http.post(uri, headers: headers, body: body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw WindowMeshApiException(res.statusCode, res.body);
    }
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw const FormatException('Invalid JSON from window mesh API');
    }
    return map;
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

import 'package:flutter/foundation.dart';

/// Base URL for [WindowMeshApiClient] (no trailing slash).
///
/// Set at compile time, e.g.:
/// `flutter run --dart-define=WINDOW_MESH_API_BASE_URL=http://10.0.2.2:8787`
/// (Android emulator → host `localhost:8787`).
///
/// If empty, [kDebugMode] uses `http://127.0.0.1:8787` (iOS Simulator / desktop);
/// in **release** an empty value disables generation until configured.
class WindowMeshApiConfig {
  WindowMeshApiConfig._();

  static const String _fromEnv = String.fromEnvironment(
    'WINDOW_MESH_API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    final raw = _fromEnv.trim();
    if (raw.isNotEmpty) {
      return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
    }
    if (kDebugMode) {
      return 'http://127.0.0.1:8787';
    }
    return '';
  }

  static bool get isConfigured => baseUrl.isNotEmpty;

  static Uri uri(String path) {
    final p = path.startsWith('/') ? path : '/$path';
    return Uri.parse(baseUrl).resolve(p);
  }
}

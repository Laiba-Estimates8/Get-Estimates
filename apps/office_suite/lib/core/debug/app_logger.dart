import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

class AppLogger {
  static bool get _enabled => kDebugMode;

  static void nav(String message) => _log('Nav', message);
  static void page(String message) => _log('Page', message);
  static void firestore(String message) => _log('Firestore', message);
  static void http(String message) => _log('Http', message);
  static void auth(String message) => _log('Auth', message);
  static void attendance(String message) => _log('Attendance', message);
  static void messaging(String message) => _log('Messaging', message);
  static void hr(String message) => _log('HR', message);

  static void _log(String scope, String message) {
    if (!_enabled) return;
    developer.log(message, name: 'OfficeSuite:$scope');
  }

  static Map<String, String> redactHeaders(Map<String, String> headers) {
    final out = <String, String>{};
    for (final entry in headers.entries) {
      final key = entry.key;
      final normalized = key.trim().toLowerCase();
      if (normalized == 'authorization' ||
          normalized == 'x-api-key' ||
          normalized.contains('secret') ||
          normalized.contains('token')) {
        out[key] = '<redacted>';
      } else {
        out[key] = entry.value;
      }
    }
    return out;
  }
}

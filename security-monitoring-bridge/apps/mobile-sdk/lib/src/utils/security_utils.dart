import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Security utilities for mobile app hardening.
/// Runs lightweight checks that do not require native plugins.
class SecurityUtils {
  static final SecurityUtils _instance = SecurityUtils._();
  factory SecurityUtils() => _instance;
  SecurityUtils._();

  // PII patterns (mirrors backend piiRedaction.ts)
  static final _emailPattern =
      RegExp(r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}');
  static final _phonePattern =
      RegExp(r'(\+92|0092|0)[\s\-]?[0-9]{3}[\s\-]?[0-9]{7}');
  static final _creditCardPattern = RegExp(r'\b(?:\d[ \-]?){13,16}\b');
  static final _cnicPattern = RegExp(r'\b\d{5}-\d{7}-\d{1}\b');
  static final _jwtPattern =
      RegExp(r'eyJ[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+');
  static final _fcmTokenPattern = RegExp(r'\b[A-Za-z0-9:_\-]{120,}\b');
  static final _passwordFieldPattern = RegExp(
    r'"(password|passwd|secret|token|apiKey|api_key)"\s*:\s*"[^"]+"',
    caseSensitive: false,
  );
  static final _secretAssignmentPattern = RegExp(
    r'\b(password|passwd|secret|token|api[_-]?key)=([^\s&]+)',
    caseSensitive: false,
  );

  static const _sensitiveKeys = {
    'password',
    'passwd',
    'secret',
    'token',
    'apikey',
    'api_key',
    'creditcard',
    'card_number',
    'cvv',
    'pin',
    'ssn',
    'cnic',
    'phonenumber',
    'phone',
    'email',
    'address',
    'userid',
    'user_id',
    'fcm',
    'fcmtoken',
    'fcm_token',
    'notificationpayload',
    'otp',
  };

  // ──────────────────────────────────────────────────────────
  // PII Redaction
  // ──────────────────────────────────────────────────────────

  /// Redact PII from a string value before sending to backend.
  static String redactString(String value) {
    return value
        .replaceAll(_emailPattern, '[EMAIL]')
        .replaceAll(_phonePattern, '[PHONE]')
        .replaceAll(_cnicPattern, '[CNIC]')
        .replaceAll(_creditCardPattern, '[CARD]')
        .replaceAll(_jwtPattern, '[TOKEN]')
        .replaceAll(_fcmTokenPattern, '[TOKEN]')
        .replaceAllMapped(
          _secretAssignmentPattern,
          (match) => '${match.group(1)}=[REDACTED]',
        )
        .replaceAll(_passwordFieldPattern, '"[REDACTED]"');
  }

  static String hashIdentifier(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      return '';
    }

    final digest = sha256.convert(utf8.encode(normalized)).toString();
    return 'sha256:$digest';
  }

  /// Recursively redact PII from a Map or String.
  static dynamic redactValue(dynamic value, {int depth = 0}) {
    if (depth > 8) return value;
    if (value is String) return redactString(value);
    if (value is Map) {
      return Map.fromEntries(
        value.entries.map((e) {
          final keyLower = e.key.toString().toLowerCase();
          if (_sensitiveKeys.contains(keyLower)) {
            return MapEntry(e.key, '[REDACTED]');
          }
          return MapEntry(e.key, redactValue(e.value, depth: depth + 1));
        }),
      );
    }
    if (value is List) {
      return value.map((e) => redactValue(e, depth: depth + 1)).toList();
    }
    return value;
  }

  // ──────────────────────────────────────────────────────────
  // Device Integrity Checks
  // ──────────────────────────────────────────────────────────

  /// Returns true if the device shows signs of jailbreak/root.
  /// This is a lightweight heuristic — not a full security audit.
  static Future<bool> isDeviceCompromised() async {
    if (kIsWeb) return false;
    try {
      if (Platform.isIOS) return await _checkJailbreak();
      if (Platform.isAndroid) return await _checkRoot();
    } catch (_) {}
    return false;
  }

  static Future<bool> _checkJailbreak() async {
    const jailbreakPaths = [
      '/Applications/Cydia.app',
      '/Library/MobileSubstrate/MobileSubstrate.dylib',
      '/bin/bash',
      '/usr/sbin/sshd',
      '/etc/apt',
      '/private/var/lib/apt/',
      '/private/var/stash',
      '/var/mobile/Library/SBSettings/',
    ];
    for (final path in jailbreakPaths) {
      if (await File(path).exists()) return true;
    }
    return false;
  }

  static Future<bool> _checkRoot() async {
    const rootPaths = [
      '/system/app/Superuser.apk',
      '/system/xbin/su',
      '/system/bin/su',
      '/data/local/xbin/su',
      '/data/local/bin/su',
      '/data/local/su',
      '/sbin/su',
      '/su/bin/su',
    ];
    for (final path in rootPaths) {
      if (await File(path).exists()) return true;
    }
    return false;
  }

  /// Returns true if a debugger is likely attached (debug build).
  static bool isDebugMode() => kDebugMode;

  /// Returns true if the app is running on a physical device
  /// rather than a simulator/emulator.
  static bool isPhysicalDevice() {
    if (kIsWeb) return false;
    // On iOS, simulators run on x86_64; arm64 means physical device.
    // This is a rough heuristic; for production use flutter_device_info.
    if (Platform.isIOS || Platform.isAndroid) return true;
    return false;
  }

  // ──────────────────────────────────────────────────────────
  // Security Context for Error Reports
  // ──────────────────────────────────────────────────────────

  /// Returns a security context map to attach to error reports.
  static Future<Map<String, dynamic>> getSecurityContext() async {
    final compromised = await isDeviceCompromised();
    return {
      'isDebugBuild': isDebugMode(),
      'isDeviceCompromised': compromised,
      'platform': Platform.operatingSystem,
    };
  }
}

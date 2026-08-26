import 'dart:convert';

class LogRedactor {
  const LogRedactor._();

  static const sensitiveHeaderKeys = <String>{
    'authorization',
    'proxy-authorization',
    'x-api-key',
    'api-key',
    'cookie',
    'set-cookie',
    'x-auth-token',
    'x-access-token',
  };

  static const tokenKeys = <String>{
    'token',
    'accessToken',
    'refreshToken',
    'idToken',
    'customToken',
    'bearerToken',
    'authToken',
  };

  static const otpKeys = <String>{
    'otp',
    'otpCode',
    'verificationCode',
    'smsCode',
    'whatsappOtp',
  };

  static const phoneKeys = <String>{
    'phone',
    'phoneNumber',
    'phoneE164',
    'mobile',
    'phoneDigits',
    'contactPersonMobileNumber',
    'authPhone',
  };

  static const identityKeys = <String>{
    'cnic',
    'nationalId',
    'identityNumber',
    'license',
    'licenseNumber',
    'kyc',
    'ntn',
    'payerName',
  };

  static const privatePathKeys = <String>{
    'localPath',
    'localImagePath',
    'storagePath',
    'proofStoragePath',
    'documentUrl',
    'downloadUrl',
    'licenseUrl',
  };

  static Map<String, Object?> redactMap(Map<String, Object?> values) {
    final redacted = <String, Object?>{};
    values.forEach((key, value) {
      redacted[key] = redactValue(key, value);
    });
    return redacted;
  }

  static Map<String, String> redactHeaders(Map<String, String> headers) {
    final redacted = <String, String>{};
    headers.forEach((key, value) {
      redacted[key] = (redactValue(key, value) ?? '').toString();
    });
    return redacted;
  }

  static Object? redactValue(String key, Object? value) {
    final normalizedKey = key.trim().toLowerCase();
    if (value == null) return null;

    if (_matchesSensitiveHeaderKey(normalizedKey)) {
      return _maskedLabel(normalizedKey, 'REDACTED_HEADER');
    }
    if (_matchesKey(normalizedKey, tokenKeys)) {
      return redactToken(value.toString());
    }
    if (_matchesKey(normalizedKey, otpKeys)) {
      return redactOtp(value.toString());
    }
    if (_matchesKey(normalizedKey, phoneKeys)) {
      return maskPhone(value.toString());
    }
    if (_matchesKey(normalizedKey, identityKeys)) {
      return 'REDACTED_IDENTITY';
    }
    if (_matchesKey(normalizedKey, privatePathKeys)) {
      return 'REDACTED_PATH';
    }
    if (value is Map) {
      return redactMap(
        value.map((mapKey, mapValue) => MapEntry(mapKey.toString(), mapValue)),
      );
    }
    if (value is List) {
      return value
          .map(
            (item) => item is Map
                ? redactMap(
                    item.map(
                      (mapKey, mapValue) =>
                          MapEntry(mapKey.toString(), mapValue),
                    ),
                  )
                : _jsonSafeValue(item),
          )
          .toList(growable: false);
    }
    if (value is String && _looksLikeJson(value)) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) {
          return jsonEncode(
            redactMap(
              decoded.map(
                (mapKey, mapValue) => MapEntry(mapKey.toString(), mapValue),
              ),
            ),
          );
        }
        if (decoded is List) {
          return jsonEncode(
            decoded
                .map(
                  (item) => item is Map
                      ? redactMap(
                          item.map(
                            (mapKey, mapValue) =>
                                MapEntry(mapKey.toString(), mapValue),
                          ),
                        )
                      : item,
                )
                .toList(growable: false),
          );
        }
      } catch (_) {
        // Keep the original string when it is not valid JSON.
      }
    }
    return _jsonSafeValue(value);
  }

  static Object? _jsonSafeValue(Object? value) {
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }
    if (value is DateTime) return value.toUtc().toIso8601String();
    if (value is Iterable) {
      return value.map(_jsonSafeValue).toList(growable: false);
    }
    return value.toString();
  }

  static String redactToken(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'REDACTED_TOKEN';
    if (trimmed.length <= 8) return 'REDACTED_TOKEN';
    return '${trimmed.substring(0, 4)}...${trimmed.substring(trimmed.length - 4)}';
  }

  static String redactOtp(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'REDACTED_OTP';
    return 'REDACTED_OTP';
  }

  static String maskPhone(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '****';
    if (digits.length <= 4) return '****';
    final lastFour = digits.substring(digits.length - 4);
    return '***$lastFour';
  }

  static bool _looksLikeJson(String value) {
    final trimmed = value.trimLeft();
    return trimmed.startsWith('{') || trimmed.startsWith('[');
  }

  static bool _matchesKey(String key, Set<String> candidates) {
    for (final candidate in candidates) {
      final normalizedCandidate = candidate.toLowerCase();
      if (key == normalizedCandidate || key.contains(normalizedCandidate)) {
        return true;
      }
    }
    return false;
  }

  static bool _matchesSensitiveHeaderKey(String key) {
    if (sensitiveHeaderKeys.contains(key)) {
      return true;
    }
    return key.contains('authorization') ||
        key.contains('authheader') ||
        key.contains('api-key') ||
        key.contains('cookie');
  }

  static String _maskedLabel(String key, String fallback) {
    if (key.isEmpty) return fallback;
    return fallback;
  }
}

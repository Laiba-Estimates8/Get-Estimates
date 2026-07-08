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
    'authvalue',
    'accessToken',
    'refreshToken',
    'idToken',
    'customToken',
    'bearerToken',
    'authToken',
    'webhookSecret',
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

  static const emailKeys = <String>{
    'email',
    'officeEmail',
    'userEmail',
    'contactEmail',
    'workEmail',
  };

  static const employeeIdKeys = <String>{
    'employeeId',
    'employee_id',
    'staffId',
  };

  static const identityKeys = <String>{
    'cnic',
    'nationalId',
    'identityNumber',
    'license',
    'licenseNumber',
    'kyc',
    'documentUrl',
    'licenseUrl',
    'licenseStoragePath',
    'storagePath',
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
      return 'REDACTED_HEADER';
    }
    if (_matchesKey(normalizedKey, tokenKeys)) {
      return redactToken(value.toString());
    }
    if (_matchesKey(normalizedKey, emailKeys)) {
      return redactEmail(value.toString());
    }
    if (_matchesKey(normalizedKey, employeeIdKeys)) {
      return redactEmployeeId(value.toString());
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
    if (_looksLikeUrlKey(normalizedKey)) {
      return redactUrl(value.toString());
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
                : item,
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
        return value;
      }
    }
    return value;
  }

  static String redactToken(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.length <= 8) return 'REDACTED_TOKEN';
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
    if (digits.isEmpty || digits.length <= 4) return '****';
    final lastFour = digits.substring(digits.length - 4);
    return '***$lastFour';
  }

  static String redactEmail(String value) {
    final raw = value.trim();
    if (raw.isEmpty) return '';
    final at = raw.indexOf('@');
    if (at <= 1) return '***';
    return '${raw.substring(0, 1)}***${raw.substring(at)}';
  }

  static String redactEmployeeId(String value) {
    final raw = value.trim();
    if (raw.isEmpty) return '';
    if (raw.length <= 4) return '****';
    if (raw.length <= 6) {
      return '${raw.substring(0, 1)}***${raw.substring(raw.length - 1)}';
    }
    return '${raw.substring(0, 2)}***${raw.substring(raw.length - 2)}';
  }

  static String redactUrl(String value) {
    final raw = value.trim();
    if (raw.isEmpty) return raw;
    final uri = Uri.tryParse(raw);
    if (uri == null) return raw;
    final query = uri.queryParameters;
    if (query.isEmpty) return raw;
    final redactedQuery = <String, String>{};
    query.forEach((key, queryValue) {
      redactedQuery[key] = (redactValue(key, queryValue) ?? '').toString();
    });
    return uri.replace(queryParameters: redactedQuery).toString();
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

  static bool _looksLikeUrlKey(String key) {
    return key == 'url' ||
        key == 'baseurl' ||
        key.endsWith('url') ||
        key.endsWith('uri') ||
        key.endsWith('endpoint');
  }
}

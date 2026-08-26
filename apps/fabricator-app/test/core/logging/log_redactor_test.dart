import 'package:app/core/logging/log_redactor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('redacts token, otp, and sensitive headers', () {
    final fields = <String, Object?>{
      'accessToken': 'abcdef1234567890',
      'otpCode': '123456',
      'phoneNumber': '+923001234567',
      'authHeader': 'Bearer abcdef1234567890',
      'payload': <String, Object?>{'authorization': 'Bearer abcdef1234567890'},
    };

    final redacted = LogRedactor.redactMap(fields);

    expect(redacted['accessToken'], 'abcd...7890');
    expect(redacted['otpCode'], 'REDACTED_OTP');
    expect(redacted['phoneNumber'], '***4567');
    expect(redacted['authHeader'], 'REDACTED_HEADER');
    expect(
      (redacted['payload'] as Map<String, Object?>)['authorization'],
      'REDACTED_HEADER',
    );
  });

  test('redacts headers map consistently', () {
    final headers = LogRedactor.redactHeaders(<String, String>{
      'Authorization': 'Bearer abcdef1234567890',
      'X-Api-Key': 'api-key-value',
      'Accept': 'application/json',
    });

    expect(headers['Authorization'], 'REDACTED_HEADER');
    expect(headers['X-Api-Key'], 'REDACTED_HEADER');
    expect(headers['Accept'], 'application/json');
  });

  test('redacts identity fields recursively', () {
    final redacted = LogRedactor.redactMap(<String, Object?>{
      'cnic': '35202-1234567-1',
      'ntnNumber': '1234567-8',
      'payerName': 'Private Person',
      'localImagePath': '/private/payment-proof.jpg',
      'payload': <String, Object?>{'licenseNumber': 'LIC-123456'},
      'items': <Object?>[
        <String, Object?>{'kycStatusPayload': 'raw-kyc-data'},
      ],
    });

    expect(redacted['cnic'], 'REDACTED_IDENTITY');
    expect(redacted['ntnNumber'], 'REDACTED_IDENTITY');
    expect(redacted['payerName'], 'REDACTED_IDENTITY');
    expect(redacted['localImagePath'], 'REDACTED_PATH');
    expect(
      (redacted['payload'] as Map<String, Object?>)['licenseNumber'],
      'REDACTED_IDENTITY',
    );
    expect(
      ((redacted['items'] as List<Object?>).first
          as Map<String, Object?>)['kycStatusPayload'],
      'REDACTED_IDENTITY',
    );
  });

  test('redacts identity fields inside JSON arrays', () {
    final redacted = LogRedactor.redactValue(
      'responseBody',
      '[{"nationalId":"12345","safe":"ok"}]',
    );

    expect(redacted, '[{"nationalId":"REDACTED_IDENTITY","safe":"ok"}]');
  });

  test('redacts phone and otp fields inside JSON arrays', () {
    final redacted = LogRedactor.redactValue(
      'responseBody',
      '[{"phoneDigits":"03001234567","otp":"123456","safe":"ok"}]',
    );

    expect(
      redacted,
      '[{"phoneDigits":"***4567","otp":"REDACTED_OTP","safe":"ok"}]',
    );
  });

  test('converts exception and type metadata into JSON-safe strings', () {
    final redacted = LogRedactor.redactMap(<String, Object?>{
      'errorType': StateError('failed').runtimeType,
      'error': StateError('failed'),
      'nested': <Object?>[StateError('nested').runtimeType],
    });

    expect(redacted['errorType'], 'StateError');
    expect(redacted['error'], contains('Bad state: failed'));
    expect(redacted['nested'], <Object?>['StateError']);
  });
}

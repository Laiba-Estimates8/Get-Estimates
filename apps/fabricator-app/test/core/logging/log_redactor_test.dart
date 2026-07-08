import 'package:app/core/logging/log_redactor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('redacts token, otp, and sensitive headers', () {
    final fields = <String, Object?>{
      'accessToken': 'abcdef1234567890',
      'otpCode': '123456',
      'phoneNumber': '+923001234567',
      'payload': <String, Object?>{
        'authorization': 'Bearer abcdef1234567890',
      },
    };

    final redacted = LogRedactor.redactMap(fields);

    expect(redacted['accessToken'], 'abcd...7890');
    expect(redacted['otpCode'], 'REDACTED_OTP');
    expect(redacted['phoneNumber'], '***4567');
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
}

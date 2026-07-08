import 'dart:convert';

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    HomeownerLogger.clearTrace();
    HomeownerLogger.testListener = null;
  });

  tearDown(() {
    HomeownerLogger.clearTrace();
    HomeownerLogger.testListener = null;
  });

  test('redacts structured sensitive fields', () {
    final lines = <String>[];
    HomeownerLogger.testListener = lines.add;

    HomeownerLogger.info('redaction_test', <String, Object?>{
      'feature': 'auth',
      'route': '/otp',
      'traceId': 'trace-redaction',
      'phoneNumber': '+92 300 1112233',
      'otpCode': '123456',
      'accessToken': 'abcd1234secret9876',
      'authorization': 'Bearer super-secret-token',
      'payload': <String, Object?>{
        'cnic': '3520212345671',
        'contactPersonMobileNumber': '+92 311 2223344',
      },
    });

    expect(lines, hasLength(1));
    final payload = _decodePayload(lines.single);
    final metadata = Map<String, dynamic>.from(
      payload['metadata'] as Map<String, dynamic>,
    );

    expect(payload['event'], 'redaction_test');
    expect(metadata['phoneNumber'], '****');
    expect(metadata['otpCode'], 'REDACTED_OTP');
    expect(metadata['accessToken'], 'abcd...9876');
    expect(metadata['authorization'], 'REDACTED_HEADER');

    final nestedPayload = Map<String, dynamic>.from(
      metadata['payload'] as Map<String, dynamic>,
    );
    expect(nestedPayload['cnic'], 'REDACTED_IDENTITY');
    expect(nestedPayload['contactPersonMobileNumber'], '****');
  });
}

Map<String, dynamic> _decodePayload(String line) {
  const prefix = '[HomeownerLog] ';
  final encoded = line.startsWith(prefix)
      ? line.substring(prefix.length)
      : line;
  return jsonDecode(encoded) as Map<String, dynamic>;
}

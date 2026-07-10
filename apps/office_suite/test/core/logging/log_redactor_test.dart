import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/core/logging/log_redactor.dart';

void main() {
  group('LogRedactor', () {
    test('redacts authorization headers', () {
      final headers = LogRedactor.redactHeaders(<String, String>{
        'Authorization': 'Bearer secret-token-value',
        'Accept': 'application/json',
      });

      expect(headers['Authorization'], 'REDACTED_HEADER');
      expect(headers['Accept'], 'application/json');
    });

    test('masks phone numbers', () {
      expect(LogRedactor.maskPhone('+92 300 1234567'), '***4567');
    });

    test('masks emails', () {
      expect(
        LogRedactor.redactEmail('safiullah@getestimates.pk'),
        's***@getestimates.pk',
      );
    });

    test('redacts email fields inside metadata maps', () {
      final fields = LogRedactor.redactMap(<String, Object?>{
        'userEmail': 'ops@getestimates.pk',
      });

      expect(fields['userEmail'], 'o***@getestimates.pk');
    });

    test('masks employee ids', () {
      expect(LogRedactor.redactEmployeeId('SA123456'), 'SA***56');
    });

    test('redacts token-like values', () {
      expect(LogRedactor.redactToken('abcd1234efgh5678'), 'abcd...5678');
    });

    test('redacts sensitive query params in urls', () {
      expect(
        LogRedactor.redactUrl(
          'https://api.example.com/health?token=abcd1234efgh5678&workspace=ops',
        ),
        'https://api.example.com/health?token=abcd...5678&workspace=ops',
      );
    });
  });
}

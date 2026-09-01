import 'package:error_monitoring_sdk/src/utils/security_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('redacts query-style secret assignments', () {
    expect(
      SecurityUtils.redactString(
        'request failed token=secret-token-123 password=hunter2',
      ),
      'request failed token=[REDACTED] password=[REDACTED]',
    );
  });
}

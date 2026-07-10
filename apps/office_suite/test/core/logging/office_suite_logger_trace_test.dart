import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';

void main() {
  test('OfficeSuiteLogger emits trace-aware structured payloads', () {
    final lines = <String>[];
    OfficeSuiteLogger.testListener = lines.add;
    OfficeSuiteLogger.clearTrace();

    final traceId = OfficeSuiteLogger.traceId('test');
    OfficeSuiteLogger.activateTrace(traceId);
    OfficeSuiteLogger.info('ui_action', <String, Object?>{
      'feature': 'vendors',
      'route': '/vendors',
      'uid': 'uid-1',
      'action': 'open_vendor_modal',
    });

    expect(lines, isNotEmpty);
    final payload =
        jsonDecode(lines.single.replaceFirst('$officeSuitePrefix ', ''))
            as Map<String, dynamic>;
    final metadata = payload['metadata'] as Map<String, dynamic>;

    expect(payload['app'], 'office-suite');
    expect(payload['event'], 'ui_action');
    expect(metadata['traceId'], traceId);
    expect(metadata['route'], '/vendors');
    expect(metadata['feature'], 'vendors');

    OfficeSuiteLogger.testListener = null;
    OfficeSuiteLogger.clearTrace();
  });

  test('OfficeSuiteLogger redacts HTTP helper metadata', () {
    final lines = <String>[];
    OfficeSuiteLogger.testListener = lines.add;
    OfficeSuiteLogger.clearTrace();

    OfficeSuiteLogger.httpRequestStart(
      method: 'GET',
      url:
          'https://api.example.com/health?token=abcd1234efgh5678&workspace=ops',
      headers: <String, String>{
        'Authorization': 'Bearer secret-token-value',
        'Accept': 'application/json',
      },
      fields: <String, Object?>{
        'feature': 'integrations',
        'route': '/integrations/api-connections',
        'traceId': 'trace-http-1',
      },
    );

    final payload =
        jsonDecode(lines.single.replaceFirst('$officeSuitePrefix ', ''))
            as Map<String, dynamic>;
    final metadata = payload['metadata'] as Map<String, dynamic>;
    final headers = metadata['headers'] as Map<String, dynamic>;

    expect(payload['event'], 'http_request_start');
    expect(metadata['url'], contains('token=abcd...5678'));
    expect(headers['Authorization'], 'REDACTED_HEADER');

    OfficeSuiteLogger.testListener = null;
    OfficeSuiteLogger.clearTrace();
  });
}

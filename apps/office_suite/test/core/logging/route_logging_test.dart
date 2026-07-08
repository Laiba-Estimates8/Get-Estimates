import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/core/logging/route_logging.dart';

void main() {
  tearDown(() {
    OfficeSuiteLogger.testListener = null;
    OfficeSuiteLogger.clearTrace();
  });

  test('route navigate events keep aligned metadata fields', () {
    final lines = <String>[];
    OfficeSuiteLogger.testListener = lines.add;

    OfficeSuiteRouteLogger.openModule(
      fromRoute: OfficeSuiteLogger.homeRoute,
      toRoute: '/vendors',
      role: 'cto',
      uid: 'uid-1',
    );
    OfficeSuiteRouteLogger.completeModule(
      fromRoute: OfficeSuiteLogger.homeRoute,
      toRoute: '/vendors',
      role: 'cto',
      uid: 'uid-1',
    );

    expect(lines, hasLength(2));

    final startPayload = _payloadFor(lines[0]);
    final completePayload = _payloadFor(lines[1]);
    final startMetadata = startPayload['metadata'] as Map<String, dynamic>;
    final completeMetadata =
        completePayload['metadata'] as Map<String, dynamic>;

    expect(startPayload['event'], 'route_navigate_start');
    expect(startMetadata['route'], '/vendors');
    expect(startMetadata['fromRoute'], OfficeSuiteLogger.homeRoute);
    expect(startMetadata['toRoute'], '/vendors');
    expect(startMetadata['feature'], OfficeSuiteLogger.navigationFeature);
    expect(startMetadata['role'], 'cto');

    expect(completePayload['event'], 'route_navigate_complete');
    expect(completeMetadata['route'], '/vendors');
    expect(completeMetadata['fromRoute'], OfficeSuiteLogger.homeRoute);
    expect(completeMetadata['toRoute'], '/vendors');
    expect(completeMetadata['feature'], OfficeSuiteLogger.navigationFeature);
    expect(completeMetadata['traceId'], startMetadata['traceId']);
  });

  test('route pop keeps the source route and active trace id', () {
    final lines = <String>[];
    OfficeSuiteLogger.testListener = lines.add;

    OfficeSuiteRouteLogger.openModule(
      fromRoute: OfficeSuiteLogger.homeRoute,
      toRoute: '/vendors',
      role: 'cto',
    );
    OfficeSuiteRouteLogger.pop(
      fromRoute: '/vendors',
      toRoute: OfficeSuiteLogger.homeRoute,
      role: 'cto',
    );

    final popPayload = _payloadFor(lines.last);
    final popMetadata = popPayload['metadata'] as Map<String, dynamic>;

    expect(popPayload['event'], 'route_pop');
    expect(popMetadata['route'], '/vendors');
    expect(popMetadata['fromRoute'], '/vendors');
    expect(popMetadata['toRoute'], OfficeSuiteLogger.homeRoute);
    expect(popMetadata['feature'], OfficeSuiteLogger.navigationFeature);
    expect(popMetadata['role'], 'cto');
    expect(popMetadata['traceId'], isNotEmpty);
  });

  test('route blocked keeps reason and source route aligned', () {
    final lines = <String>[];
    OfficeSuiteLogger.testListener = lines.add;

    OfficeSuiteRouteLogger.blocked(
      fromRoute: '/dashboard',
      toRoute: '/api-connections',
      reason: 'role_not_allowed',
      role: 'sales',
    );

    final payload = _payloadFor(lines.single);
    final metadata = payload['metadata'] as Map<String, dynamic>;

    expect(payload['event'], 'route_blocked');
    expect(payload['level'], 'warn');
    expect(metadata['route'], '/dashboard');
    expect(metadata['fromRoute'], '/dashboard');
    expect(metadata['toRoute'], '/api-connections');
    expect(metadata['role'], 'sales');
    expect(metadata['reason'], 'role_not_allowed');
    expect(metadata['feature'], OfficeSuiteLogger.navigationFeature);
    expect(metadata['traceId'], isNotEmpty);
  });
}

Map<String, dynamic> _payloadFor(String line) {
  return jsonDecode(line.replaceFirst('$officeSuitePrefix ', ''))
      as Map<String, dynamic>;
}

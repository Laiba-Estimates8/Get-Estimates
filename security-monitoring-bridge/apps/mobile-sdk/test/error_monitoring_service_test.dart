import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

void main() {
  group('ErrorMonitoringService', () {
    late ErrorMonitoringService service;

    setUp(() {
      service = ErrorMonitoringService();
    });

    tearDown(() async {
      await service.dispose();
    });

    test('singleton pattern returns same instance', () {
      final service1 = ErrorMonitoringService();
      final service2 = ErrorMonitoringService();
      expect(identical(service1, service2), true);
    });

    test('init initializes service successfully', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      // Service should be initialized
      final stats = await service.getStats();
      expect(stats.containsKey('initialized'), true);
    });

    test('logError queues error for sync', () async {
      final releaseResponse = Completer<void>();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        await request.drain<void>();
        await releaseResponse.future;
        request.response.statusCode = HttpStatus.ok;
        request.response.write('{}');
        await request.response.close();
      });

      await service.init(
        apiUrl: 'http://${server.address.host}:${server.port}',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      await service.logError(
        'Test error',
        error: Exception('test'),
        severity: ErrorSeverity.high,
      );

      // Error should be queued
      final stats = await service.getStats();
      expect(stats['pendingErrors'], greaterThan(0));

      releaseResponse.complete();
      await service.dispose();
      await server.close(force: true);
    });

    test('logEvent creates event', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      await service.logEvent('test_event', severity: EventSeverity.info);

      final stats = await service.getStats();
      expect(stats['pendingErrors'], greaterThan(0));
    });

    test('event severities match the backend ingestion contract', () async {
      final receivedErrors = <Map<String, dynamic>>[];
      final receivedAllSeverities = Completer<void>();
      const expectedTypes = {
        'app_initialized',
        'info_event',
        'warning_event',
        'error_event',
        'critical_event',
      };
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final body = await utf8.decoder.bind(request).join();
        final payload = jsonDecode(body) as Map<String, dynamic>;
        receivedErrors.addAll(
          (payload['errors'] as List<dynamic>).cast<Map<String, dynamic>>(),
        );
        final receivedTypes =
            receivedErrors.map((error) => error['errorType'] as String).toSet();
        if (!receivedAllSeverities.isCompleted &&
            receivedTypes.containsAll(expectedTypes)) {
          receivedAllSeverities.complete();
        }
        request.response.statusCode = HttpStatus.ok;
        request.response.write('{}');
        await request.response.close();
      });

      await service.init(
        apiUrl: 'http://${server.address.host}:${server.port}',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      await service.logEvent('info_event', severity: EventSeverity.info);
      await service.logEvent('warning_event', severity: EventSeverity.warning);
      await service.logEvent('error_event', severity: EventSeverity.error);
      await service.logEvent(
        'critical_event',
        severity: EventSeverity.critical,
      );
      await service.forceSync();

      await receivedAllSeverities.future.timeout(const Duration(seconds: 5));
      final severitiesByType = <String, dynamic>{
        for (final error in receivedErrors)
          error['errorType'] as String: error['severity'],
      };
      expect(severitiesByType['app_initialized'], 'low');
      expect(severitiesByType['info_event'], 'low');
      expect(severitiesByType['warning_event'], 'medium');
      expect(severitiesByType['error_event'], 'high');
      expect(severitiesByType['critical_event'], 'critical');

      await server.close(force: true);
    });

    test('setUserId updates user context', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      service.setUserId('user-123');

      // User should be set (verified via subsequent logs)
      await service.logEvent('test_event');
      final stats = await service.getStats();
      expect(stats['pendingErrors'], greaterThan(0));
    });

    test('clearUserId removes user context', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      service.setUserId('user-123');
      service.clearUserId();

      // User should be cleared
      await service.logEvent('test_event');
    });

    test('logSecurityEvent logs security event', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      await service.logSecurityEvent(
        SecurityEventType.jailbroken,
        details: {'detected': true},
      );

      final stats = await service.getStats();
      expect(stats['pendingErrors'], greaterThan(0));
    });

    test('logUserAction logs user action', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      await service.logUserAction(
        'button_clicked',
        details: {'button_id': 'login_btn'},
      );

      final stats = await service.getStats();
      expect(stats['pendingErrors'], greaterThan(0));
    });

    test('logPerformanceMetric logs performance data', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      await service.logPerformanceMetric(
        'api_call',
        Duration(milliseconds: 250),
        metadata: {'endpoint': '/api/users'},
      );

      final stats = await service.getStats();
      expect(stats['pendingErrors'], greaterThan(0));
    });

    test('forceSync attempts to sync pending errors', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        await request.drain<void>();
        request.response.statusCode = HttpStatus.ok;
        request.response.write('{}');
        await request.response.close();
      });

      await service.init(
        apiUrl: 'http://${server.address.host}:${server.port}',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      await service.logError('Test error');

      // Force sync should not throw
      await service.forceSync();
      final stats = await service.getStats();
      expect(stats['pendingErrors'], 0);
      await server.close(force: true);
    });

    test('getStats returns current statistics', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      final stats = await service.getStats();

      expect(stats.containsKey('initialized'), true);
      expect(stats.containsKey('pendingErrors'), true);
      expect(stats.containsKey('totalErrors'), true);
    });

    test('dispose cleans up resources', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      // Should dispose without throwing
      await service.dispose();
    });
  });
}

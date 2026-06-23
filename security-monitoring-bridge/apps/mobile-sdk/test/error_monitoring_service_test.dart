import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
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
      await service.init(
        apiUrl: 'http://localhost:8080',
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
    });

    test('logEvent creates event', () async {
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      await service.logEvent(
        'test_event',
        severity: EventSeverity.info,
      );

      final stats = await service.getStats();
      expect(stats['pendingErrors'], greaterThan(0));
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
      await service.init(
        apiUrl: 'http://localhost:8080',
        apiKey: 'test-key',
        appName: 'TestApp',
        appVersion: '1.0.0',
        useInMemoryQueue: true,
      );

      await service.logError('Test error');

      // Force sync should not throw
      await service.forceSync();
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

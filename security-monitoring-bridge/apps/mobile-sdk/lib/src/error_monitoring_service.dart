import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:uuid/uuid.dart';

import 'models/error_event.dart';
import 'models/device_info.dart';
import 'storage/local_queue.dart';
import 'network/api_client.dart';
import 'utils/device_utils.dart';
import 'utils/logger.dart';
import 'utils/security_utils.dart';

/// Main service for error monitoring and reporting
class ErrorMonitoringService {
  static final ErrorMonitoringService _instance = ErrorMonitoringService._();

  factory ErrorMonitoringService() {
    return _instance;
  }

  ErrorMonitoringService._();

  // Configuration
  late String _apiUrl;
  late String _apiKey;
  late String _appName;
  late String _appVersion;
  String? _userId;

  // Components
  late LocalQueue _queue;
  late ApiClient _apiClient;
  late DeviceUtils _deviceUtils;
  late MonitoringLogger _logger;

  // State
  bool _initialized = false;
  Timer? _syncTimer;
  Timer? _metricsTimer;

  /// Initialize the error monitoring service
  ///
  /// Required parameters:
  /// - [apiUrl]: URL of the monitoring backend
  /// - [apiKey]: API key for authentication
  /// - [appName]: Name of the application
  /// - [appVersion]: Version of the application
  ///
  /// Optional parameters:
  /// - [userId]: ID of current user
  /// - [enableCrashlytics]: Enable Firebase Crashlytics integration
  /// - [enableNetworkLogging]: Enable network call logging
  Future<void> init({
    required String apiUrl,
    required String apiKey,
    required String appName,
    required String appVersion,
    String? userId,
    bool enableCrashlytics = true,
    bool enableNetworkLogging = true,
  }) async {
    if (_initialized) {
      _logger.warning('ErrorMonitoringService already initialized');
      return;
    }

    try {
      _apiUrl = apiUrl;
      _apiKey = apiKey;
      _appName = appName;
      _appVersion = appVersion;
      _userId = userId;

      // Initialize components
      _logger = MonitoringLogger(appName: appName);
      _deviceUtils = DeviceUtils();
      _queue = LocalQueue(appName: appName);
      _apiClient = ApiClient(
        apiUrl: apiUrl,
        apiKey: apiKey,
        appVersion: appVersion,
        deviceUtils: _deviceUtils,
        logger: _logger,
      );

      // Initialize storage
      await _queue.init();

      // Start background sync
      _startBackgroundSync();

      _initialized = true;

      _logger.info(
        'ErrorMonitoringService initialized',
        data: {
          'appName': appName,
          'appVersion': appVersion,
          'apiUrl': apiUrl,
        },
      );

      // Log initialization event with security context
      final secCtx = await SecurityUtils.getSecurityContext();
      await logEvent(
        'app_initialized',
        severity: EventSeverity.info,
        data: {
          'appName': appName,
          'appVersion': appVersion,
          ...secCtx,
        },
      );

      // Warn if running on compromised device
      if (secCtx['isDeviceCompromised'] == true) {
        await logSecurityEvent(
          SecurityEventType.jailbroken,
          details: {'platform': secCtx['platform']},
        );
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize ErrorMonitoringService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Log an error
  Future<void> logError(
    String message, {
    dynamic error,
    StackTrace? stackTrace,
    ErrorSeverity severity = ErrorSeverity.medium,
    Map<String, dynamic>? customData,
    String? errorType,
  }) async {
    if (!_initialized) {
      _logger.warning('ErrorMonitoringService not initialized');
      return;
    }

    try {
      // Redact PII client-side before building the event
      final safeMessage = SecurityUtils.redactString(message);
      final safeStack = stackTrace != null
          ? SecurityUtils.redactString(stackTrace.toString())
          : SecurityUtils.redactString(StackTrace.current.toString());
      final safeCustomData = customData != null
          ? Map<String, dynamic>.from(
              SecurityUtils.redactValue(customData) as Map,
            )
          : <String, dynamic>{};

      final event = ErrorEvent(
        id: const Uuid().v4(),
        message: safeMessage,
        severity: severity,
        errorType: errorType ?? error?.runtimeType.toString() ?? 'Unknown',
        stackTrace: safeStack,
        timestamp: DateTime.now(),
        userId: _userId,
        customData: safeCustomData,
        context: {
          'appVersion': _appVersion,
          'platform': defaultTargetPlatform.toString(),
        },
      );

      // Queue error for upload
      await _queue.addError(event);

      // Try to sync immediately if network is available
      unawaited(_syncErrors());

      _logger.debug('Error logged', data: {'errorId': event.id});
    } catch (e, stackTrace) {
      _logger.error('Failed to log error', error: e, stackTrace: stackTrace);
    }
  }

  /// Log an event
  Future<void> logEvent(
    String eventName, {
    EventSeverity severity = EventSeverity.info,
    Map<String, dynamic>? data,
  }) async {
    if (!_initialized) {
      _logger.warning('ErrorMonitoringService not initialized');
      return;
    }

    try {
      final event = ErrorEvent(
        id: const Uuid().v4(),
        message: eventName,
        severity: severity,
        errorType: eventName,
        timestamp: DateTime.now(),
        userId: _userId,
        customData: data ?? {},
      );

      await _queue.addError(event);
      _logger.info('Event logged: $eventName');
    } catch (e, stackTrace) {
      _logger.error('Failed to log event', error: e, stackTrace: stackTrace);
    }
  }

  /// Log user action (for audit trail)
  Future<void> logUserAction(
    String action, {
    Map<String, dynamic>? details,
  }) async {
    if (!_initialized) return;

    try {
      await logEvent(
        'user_action_$action',
        severity: EventSeverity.info,
        data: {
          'action': action,
          ...(details ?? {}),
        },
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to log user action', error: e, stackTrace: stackTrace);
    }
  }

  /// Log security event
  Future<void> logSecurityEvent(
    SecurityEventType type, {
    Map<String, dynamic>? details,
  }) async {
    if (!_initialized) return;

    try {
      await logEvent(
        'security_event_${type.toString()}',
        severity: EventSeverity.high,
        data: {
          'type': type.toString(),
          ...(details ?? {}),
        },
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to log security event', error: e, stackTrace: stackTrace);
    }
  }

  /// Log performance metric
  Future<void> logPerformanceMetric(
    String name,
    Duration duration, {
    Map<String, dynamic>? metadata,
  }) async {
    if (!_initialized) return;

    try {
      await logEvent(
        'performance_${name.replaceAll(' ', '_')}',
        severity: EventSeverity.info,
        data: {
          'name': name,
          'duration_ms': duration.inMilliseconds,
          ...(metadata ?? {}),
        },
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to log performance metric', error: e, stackTrace: stackTrace);
    }
  }

  /// Set user ID for tracking
  void setUserId(String userId) {
    _userId = userId;
    _logger.info('User ID set', data: {'userId': userId});
  }

  /// Clear user ID
  void clearUserId() {
    _userId = null;
    _logger.info('User ID cleared');
  }

  /// Sync errors with backend
  Future<void> _syncErrors() async {
    try {
      final errors = await _queue.getPendingErrors(limit: 50);
      if (errors.isEmpty) return;

      final success = await _apiClient.reportErrors(errors);

      if (success) {
        await _queue.markErrorsAsSynced(errors.map((e) => e.id).toList());
        _logger.debug('Errors synced successfully', data: {'count': errors.length});
      } else {
        _logger.warning('Failed to sync errors');
      }
    } catch (e, stackTrace) {
      _logger.error('Error sync failed', error: e, stackTrace: stackTrace);
    }
  }

  /// Start background sync timer
  void _startBackgroundSync() {
    // Sync every 30 seconds
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(_syncErrors());
    });

    // Metrics aggregation every 5 minutes
    _metricsTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      unawaited(_aggregateMetrics());
    });
  }

  /// Aggregate and clean up old metrics
  Future<void> _aggregateMetrics() async {
    try {
      // Clean up errors older than 7 days
      await _queue.deleteErrorsOlderThan(
        Duration(days: 7),
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to aggregate metrics', error: e, stackTrace: stackTrace);
    }
  }

  /// Force sync with backend
  Future<void> forceSync() async {
    _logger.info('Force sync initiated');
    await _syncErrors();
  }

  /// Get queue statistics
  Future<Map<String, dynamic>> getStats() async {
    if (!_initialized) {
      return {'error': 'Not initialized'};
    }

    return {
      'pendingErrors': await _queue.getPendingErrorCount(),
      'totalErrors': await _queue.getTotalErrorCount(),
      'initialized': _initialized,
    };
  }

  /// Clean up resources
  Future<void> dispose() async {
    _syncTimer?.cancel();
    _metricsTimer?.cancel();
    await _queue.close();
    _initialized = false;
    _logger.info('ErrorMonitoringService disposed');
  }
}

// ============================================================================
// ENUMS
// ============================================================================

/// Error severity levels
enum ErrorSeverity {
  low,
  medium,
  high,
  critical,
}

/// Event severity levels
enum EventSeverity {
  info,
  warning,
  error,
  critical,
}

/// Security event types
enum SecurityEventType {
  appTampered,
  jailbroken,
  debuggerAttached,
  unauthorizedAccess,
  suspiciousActivity,
  certificatePinningFailed,
  requestSignatureInvalid,
}

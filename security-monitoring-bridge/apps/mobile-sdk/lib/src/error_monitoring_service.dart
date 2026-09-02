import 'package:flutter/foundation.dart';

import 'dart:async';

import 'package:uuid/uuid.dart';

import 'models/error_event.dart';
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
  late String _appVersion;
  String? _anonymizedUserId;

  // Components
  late ErrorQueue _queue;
  late ApiClient _apiClient;
  late DeviceUtils _deviceUtils;
  late MonitoringLogger _logger;

  // State
  bool _initialized = false;
  Timer? _syncTimer;
  Timer? _metricsTimer;
  int _syncFailureCount = 0;
  DateTime? _syncBackoffUntil;
  Future<void>? _syncInFlight;
  final Map<String, DateTime> _recentEventFingerprints = <String, DateTime>{};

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
    bool useInMemoryQueue = false,
  }) async {
    if (_initialized) {
      _logger.warning('ErrorMonitoringService already initialized');
      return;
    }

    try {
      _appVersion = appVersion;
      _anonymizedUserId = userId == null
          ? null
          : SecurityUtils.hashIdentifier(userId);

      // Initialize components
      _logger = MonitoringLogger(appName: appName);
      _deviceUtils = DeviceUtils();
      _queue = useInMemoryQueue
          ? InMemoryQueue()
          : LocalQueue(appName: appName);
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
        data: {'appName': appName, 'appVersion': appVersion},
      );

      // Log initialization event with security context
      final secCtx = await SecurityUtils.getSecurityContext();
      await logEvent(
        'app_initialized',
        severity: EventSeverity.info,
        data: {'appName': appName, 'appVersion': appVersion, ...secCtx},
      );

      // Warn if running on compromised device
      if (secCtx['isDeviceCompromised'] == true) {
        await logSecurityEvent(
          SecurityEventType.jailbroken,
          details: {'platform': secCtx['platform']},
        );
      }
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to initialize ErrorMonitoringService',
        error: e,
        stackTrace: stackTrace,
      );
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
      final safeErrorType = SecurityUtils.redactString(
        errorType ?? error?.runtimeType.toString() ?? 'Unknown',
      );
      final fingerprint = _buildFingerprint(
        message: safeMessage,
        errorType: safeErrorType,
        customData: safeCustomData,
      );
      if (_shouldThrottleFingerprint(fingerprint)) {
        _logger.debug(
          'Duplicate error suppressed',
          data: {'errorType': safeErrorType},
        );
        return;
      }

      final event = ErrorEvent(
        id: const Uuid().v4(),
        message: safeMessage,
        severity: _severityToString(severity),
        errorType: safeErrorType,
        stackTrace: safeStack,
        timestamp: DateTime.now(),
        userId: _anonymizedUserId,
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
      return;
    }

    try {
      final safeEventName = SecurityUtils.redactString(eventName);
      final safeData = data != null
          ? Map<String, dynamic>.from(SecurityUtils.redactValue(data) as Map)
          : <String, dynamic>{};
      final safeStack = SecurityUtils.redactString(
        StackTrace.current.toString(),
      );
      final fingerprint = _buildFingerprint(
        message: safeEventName,
        errorType: safeEventName,
        customData: safeData,
      );
      if (_shouldThrottleFingerprint(fingerprint)) {
        _logger.debug(
          'Duplicate event suppressed',
          data: {'eventName': safeEventName},
        );
        return;
      }
      final event = ErrorEvent(
        id: const Uuid().v4(),
        message: safeEventName,
        severity: _severityToString(severity),
        errorType: safeEventName,
        stackTrace: safeStack,
        timestamp: DateTime.now(),
        userId: _anonymizedUserId,
        customData: safeData,
        context: {
          'appVersion': _appVersion,
          'platform': defaultTargetPlatform.toString(),
        },
      );

      await _queue.addError(event);
      _logger.info('Event logged: $safeEventName');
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
        data: {'action': action, ...(details ?? {})},
      );
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to log user action',
        error: e,
        stackTrace: stackTrace,
      );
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
        severity: EventSeverity.critical,
        data: {'type': type.toString(), ...(details ?? {})},
      );
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to log security event',
        error: e,
        stackTrace: stackTrace,
      );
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
      _logger.error(
        'Failed to log performance metric',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Set user ID for tracking
  void setUserId(String userId) {
    _anonymizedUserId = SecurityUtils.hashIdentifier(userId);
    _logger.info('User ID set', data: {'userId': '[ANONYMIZED]'});
  }

  /// Clear user ID
  void clearUserId() {
    _anonymizedUserId = null;
    _logger.info('User ID cleared');
  }

  /// Sync errors with backend
  Future<void> _syncErrors() {
    final activeSync = _syncInFlight;
    if (activeSync != null) return activeSync;

    final operation = _performSyncErrors();
    _syncInFlight = operation;
    return operation.whenComplete(() {
      if (identical(_syncInFlight, operation)) {
        _syncInFlight = null;
      }
    });
  }

  Future<void> _performSyncErrors() async {
    try {
      final backoffUntil = _syncBackoffUntil;
      if (backoffUntil != null && DateTime.now().isBefore(backoffUntil)) {
        return;
      }

      final errors = await _queue.getPendingErrors(limit: 50);
      if (errors.isEmpty) return;

      final success = await _apiClient.reportErrors(errors);

      if (success) {
        await _queue.markErrorsAsSynced(errors.map((e) => e.id).toList());
        _syncFailureCount = 0;
        _syncBackoffUntil = null;
        _logger.debug(
          'Errors synced successfully',
          data: {'count': errors.length},
        );
      } else {
        _registerSyncFailure();
      }
    } catch (e, stackTrace) {
      _registerSyncFailure();
      _logger.error('Error sync failed', error: e, stackTrace: stackTrace);
    }
  }

  void _registerSyncFailure() {
    _syncFailureCount += 1;
    final delayIndex = (_syncFailureCount - 1).clamp(0, 4).toInt();
    final delaySeconds = [30, 60, 120, 300, 600][delayIndex];
    _syncBackoffUntil = DateTime.now().add(Duration(seconds: delaySeconds));
    _logger.warning(
      'Failed to sync errors; backing off',
      data: {
        'failureCount': _syncFailureCount,
        'retryAfterSeconds': delaySeconds,
      },
    );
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
      await _queue.deleteErrorsOlderThan(Duration(days: 7));
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to aggregate metrics',
        error: e,
        stackTrace: stackTrace,
      );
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
    if (!_initialized) {
      return;
    }

    _syncTimer?.cancel();
    _metricsTimer?.cancel();
    await _syncInFlight;
    _apiClient.close();
    await _queue.close();
    _initialized = false;
    _syncFailureCount = 0;
    _syncBackoffUntil = null;
    _syncInFlight = null;
    _anonymizedUserId = null;
    _recentEventFingerprints.clear();
    _logger.info('ErrorMonitoringService disposed');
  }

  String _severityToString(Object severity) {
    if (severity is EventSeverity) {
      return switch (severity) {
        EventSeverity.info => 'low',
        EventSeverity.warning => 'medium',
        EventSeverity.error => 'high',
        EventSeverity.critical => 'critical',
      };
    }
    return severity.toString().split('.').last;
  }

  String _buildFingerprint({
    required String message,
    required String errorType,
    required Map<String, dynamic> customData,
  }) {
    return '$errorType|$message|${customData.toString()}';
  }

  bool _shouldThrottleFingerprint(String fingerprint) {
    final now = DateTime.now();
    _recentEventFingerprints.removeWhere(
      (_, timestamp) => now.difference(timestamp) > const Duration(minutes: 2),
    );
    final previous = _recentEventFingerprints[fingerprint];
    if (previous != null &&
        now.difference(previous) < const Duration(seconds: 30)) {
      return true;
    }
    _recentEventFingerprints[fingerprint] = now;
    return false;
  }
}

// ============================================================================
// ENUMS
// ============================================================================

/// Error severity levels
enum ErrorSeverity { low, medium, high, critical }

/// Event severity levels
enum EventSeverity { info, warning, error, critical }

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

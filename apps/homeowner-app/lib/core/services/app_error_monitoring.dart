import 'package:app/core/utils/app_debug_log.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

Future<void> reportAppError({
  required String screenName,
  required String operation,
  required String errorCategory,
  required String message,
  Object? error,
  StackTrace? stackTrace,
  ErrorSeverity severity = ErrorSeverity.medium,
  Map<String, dynamic>? context,
}) async {
  try {
    await ErrorMonitoringService().logError(
      message,
      error: error,
      stackTrace: stackTrace,
      severity: severity,
      errorType: errorCategory,
      customData: <String, dynamic>{
        'screenName': screenName,
        'operation': operation,
        'errorCategory': errorCategory,
        ...?context,
      },
    );
  } catch (monitoringError, monitoringStackTrace) {
    appDebugLog('[AppMonitoring] failed to report error: $monitoringError');
    appDebugStack(stackTrace: monitoringStackTrace);
  }
}

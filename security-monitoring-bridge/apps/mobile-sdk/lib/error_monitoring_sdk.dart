/// Error Monitoring SDK for Get Estimates mobile apps
///
/// This SDK provides comprehensive error logging, monitoring, and reporting
/// capabilities for Flutter mobile applications.
///
/// ## Installation
///
/// Add to your `pubspec.yaml`:
/// ```yaml
/// error_monitoring_sdk:
///   path: packages/error_monitoring_sdk
/// ```
///
/// ## Usage
///
/// ```dart
/// import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
///
/// void main() async {
///   // Initialize the SDK
///   await ErrorMonitoringService.init(
///     apiUrl: 'https://your-api.com',
///     apiKey: 'your-api-key',
///     appName: 'MyApp',
///     appVersion: '1.0.0',
///   );
///
///   runApp(const MyApp());
/// }
///
/// // Log errors
/// try {
///   // some code
/// } catch (e, stackTrace) {
///   ErrorMonitoringService().logError(
///     'Something went wrong',
///     error: e,
///     stackTrace: stackTrace,
///   );
/// }
///
/// // Log events
/// await ErrorMonitoringService().logEvent('user_logged_in');
///
/// // Log security events
/// await ErrorMonitoringService().logSecurityEvent(
///   SecurityEventType.jailbroken,
/// );
/// ```

// Export main service
export 'src/error_monitoring_service.dart';

// Export models
export 'src/models/error_event.dart';
export 'src/models/device_info.dart';

// Export utilities
export 'src/utils/device_utils.dart';
export 'src/utils/logger.dart';

// Export storage
export 'src/storage/local_queue.dart';

// Export network
export 'src/network/api_client.dart';

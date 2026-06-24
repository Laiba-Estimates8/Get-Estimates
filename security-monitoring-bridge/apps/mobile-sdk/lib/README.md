# Error Monitoring SDK

Comprehensive error logging, monitoring, and reporting SDK for Flutter mobile applications.

## Features

- 📊 Real-time error logging and monitoring
- 🔐 Request signing (HMAC-SHA256) for secure communication
- 💾 Local SQLite queue for offline error storage
- 📱 Device information collection
- 🔍 Automatic error categorization and severity assessment
- 📈 Performance metrics tracking
- 🎯 User action tracking and audit trails
- 🛡️ Security event detection
- ⚡ Background sync mechanism
- 📧 Email alerts for critical errors

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  error_monitoring_sdk:
    path: packages/error_monitoring_sdk
```

Then run:

```bash
flutter pub get
```

## Quick Start

### Initialize the SDK

```dart
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

void main() async {
  // Initialize error monitoring
  await ErrorMonitoringService().init(
    apiUrl: 'https://your-api.com',
    apiKey: 'your-api-key',
    appName: 'YourApp',
    appVersion: '1.0.0',
  );

  runApp(const MyApp());
}
```

### Log Errors

```dart
try {
  // Your code here
} catch (e, stackTrace) {
  await ErrorMonitoringService().logError(
    'Something went wrong',
    error: e,
    stackTrace: stackTrace,
    severity: ErrorSeverity.high,
    customData: {'userId': '123', 'action': 'login'},
  );
}
```

### Log Events

```dart
// Track user actions
await ErrorMonitoringService().logEvent(
  'user_logged_in',
  severity: EventSeverity.info,
  data: {'userId': '123'},
);

// Track performance
await ErrorMonitoringService().logPerformanceMetric(
  'api_call',
  Duration(milliseconds: 250),
  metadata: {'endpoint': '/api/users'},
);

// Track security events
await ErrorMonitoringService().logSecurityEvent(
  SecurityEventType.jailbroken,
  details: {'detected': true},
);
```

### Set User Context

```dart
// After user login
ErrorMonitoringService().setUserId('user-123');

// After user logout
ErrorMonitoringService().clearUserId();
```

## Architecture

```
┌─────────────────────────────────┐
│  ErrorMonitoringService         │ Main API
│  ├─ logError()                  │
│  ├─ logEvent()                  │
│  ├─ logSecurityEvent()          │
│  └─ logUserAction()             │
└──────────────┬──────────────────┘
               │
┌──────────────┴──────────────────┐
│  LocalQueue (SQLite)            │ Storage
│  ├─ addError()                  │
│  ├─ getPendingErrors()          │
│  └─ markErrorsAsSynced()        │
└──────────────┬──────────────────┘
               │
┌──────────────┴──────────────────┐
│  ApiClient (HTTP)               │ Network
│  ├─ reportErrors()              │
│  └─ _generateSignature()        │
└──────────────┬──────────────────┘
               │
┌──────────────┴──────────────────┐
│  Utilities                      │
│  ├─ DeviceUtils                 │
│  ├─ Logger                      │
│  └─ Models                      │
└─────────────────────────────────┘
```

## Security Features

### Request Signing
All API requests are signed using HMAC-SHA256:
- Endpoint + Method + Body + Timestamp + DeviceID are hashed
- Prevents tampering and ensures authenticity

### Secure Device ID
- Generated once and stored in secure storage
- Persists across app sessions
- Used for tracking and deduplication

### Data Privacy
- PII can be redacted before sending
- Device information collected with consent
- No sensitive data stored locally

## Configuration

### Environment Variables

```bash
# Backend URL
API_URL=https://your-backend.com

# API Key for authentication
API_KEY=your-secret-key

# Enable/disable features
ENABLE_CRASHLYTICS=true
ENABLE_NETWORK_LOGGING=true
```

## Error Severity Levels

```dart
enum ErrorSeverity {
  low,      // Minor issues
  medium,   // Moderate issues
  high,     // Significant issues
  critical, // App-breaking issues
}
```

## Event Severity Levels

```dart
enum EventSeverity {
  info,     // Informational
  warning,  // Warnings
  error,    // Errors
  critical, // Critical
}
```

## Security Event Types

```dart
enum SecurityEventType {
  appTampered,              // App signature compromised
  jailbroken,               // Device jailbroken/rooted
  debuggerAttached,         // Debugger detected
  unauthorizedAccess,       // Unauthorized access attempt
  suspiciousActivity,       // Suspicious behavior
  certificatePinningFailed, // Certificate validation failed
  requestSignatureInvalid,  // Request signature invalid
}
```

## Testing

Run tests:

```bash
flutter test
```

Generate coverage:

```bash
flutter test --coverage
```

## Performance

- **Startup Time**: < 100ms
- **Logging Time**: < 5ms per error
- **Memory Overhead**: < 5MB
- **Battery Impact**: Minimal (optimized sync)
- **Network**: Batches up to 50 errors per request

## Troubleshooting

### Errors not syncing
- Check API URL and key are correct
- Verify network connectivity
- Check server logs for request failures
- Run `ErrorMonitoringService().forceSync()`

### High memory usage
- Check for unbounded custom data
- Verify local queue is cleaning old errors
- Monitor error logging frequency

### Certificate pinning failures
- Ensure certificates are up to date
- Check certificate expiration dates
- Verify pin configuration matches backend

## API Reference

See [API_REFERENCE.md](API_REFERENCE.md) for detailed API documentation.

## Examples

See [examples/](examples/) for complete working examples.

## Support

For issues and questions, open an issue on GitHub or contact support.

## License

This SDK is proprietary and confidential.

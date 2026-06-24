# Mobile SDK Integration Guide

Complete guide to integrate the Error Monitoring SDK into Get Estimates homeowner and fabricator apps.

---

## Prerequisites

- Flutter 3.10.0+
- Dart 3.0.0+
- Both apps (homeowner & fabricator) cloned locally

---

## Step 1: Add SDK to pubspec.yaml

### For Homeowner App

Edit `apps/homeowner-app/pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Add Error Monitoring SDK
  error_monitoring_sdk:
    path: ../security-monitoring-bridge/apps/mobile-sdk
  
  # ... other dependencies
```

### For Fabricator App

Edit `apps/fabricator-app/pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Add Error Monitoring SDK
  error_monitoring_sdk:
    path: ../security-monitoring-bridge/apps/mobile-sdk
  
  # ... other dependencies
```

### Install Dependencies

```bash
# Homeowner app
cd apps/homeowner-app
flutter pub get

# Fabricator app
cd apps/fabricator-app
flutter pub get
```

---

## Step 2: Initialize SDK in main.dart

### For Homeowner App

Edit `apps/homeowner-app/lib/main.dart`:

```dart
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Get backend URL from your deployment
  const String backendUrl = 'https://monitoring-backend-xxxxx.run.app';
  const String apiKey = 'monitoring-sdk-default-key-change-in-production';
  
  try {
    // Initialize error monitoring
    await ErrorMonitoringService().init(
      apiUrl: backendUrl,
      apiKey: apiKey,
      appName: 'GetEstimates-Homeowner',
      appVersion: '1.0.0',
      enableCrashlytics: true,
      enableNetworkLogging: true,
    );
    
    logInfo('Error monitoring initialized');
  } catch (e) {
    print('Failed to initialize error monitoring: $e');
  }

  runApp(const MyApp());
}
```

### For Fabricator App

Edit `apps/fabricator-app/lib/main.dart`:

```dart
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Get backend URL from your deployment
  const String backendUrl = 'https://monitoring-backend-xxxxx.run.app';
  const String apiKey = 'monitoring-sdk-default-key-change-in-production';
  
  try {
    // Initialize error monitoring
    await ErrorMonitoringService().init(
      apiUrl: backendUrl,
      apiKey: apiKey,
      appName: 'GetEstimates-Fabricator',
      appVersion: '1.0.0',
      enableCrashlytics: true,
      enableNetworkLogging: true,
    );
    
    logInfo('Error monitoring initialized');
  } catch (e) {
    print('Failed to initialize error monitoring: $e');
  }

  runApp(const MyApp());
}
```

---

## Step 3: Log Errors Throughout App

### In Try-Catch Blocks

```dart
try {
  // Your code here
  await someAsyncOperation();
} catch (e, stackTrace) {
  await ErrorMonitoringService().logError(
    'Operation failed',
    error: e,
    stackTrace: stackTrace,
    severity: ErrorSeverity.high,
    customData: {
      'operation': 'someAsyncOperation',
      'userId': currentUser?.id,
    },
  );
}
```

### Log User Actions

```dart
// When user logs in
ErrorMonitoringService().setUserId(user.id);
await ErrorMonitoringService().logUserAction(
  'login',
  details: {
    'email': user.email,
    'provider': 'email',
  },
);

// When user logs out
await ErrorMonitoringService().logUserAction('logout');
ErrorMonitoringService().clearUserId();
```

### Log Security Events

```dart
// If jailbreak/root detected
if (await DeviceUtils().isDeviceTampered()) {
  await ErrorMonitoringService().logSecurityEvent(
    SecurityEventType.jailbroken,
    details: {
      'severity': 'high',
      'action': 'block_app_features',
    },
  );
}
```

### Log Performance Metrics

```dart
final stopwatch = Stopwatch()..start();

try {
  final result = await apiClient.fetchData();
  stopwatch.stop();
  
  await ErrorMonitoringService().logPerformanceMetric(
    'fetch_data_api',
    stopwatch.elapsed,
    metadata: {
      'endpoint': '/api/data',
      'success': true,
      'dataSize': result.length,
    },
  );
} catch (e) {
  stopwatch.stop();
  await ErrorMonitoringService().logPerformanceMetric(
    'fetch_data_api',
    stopwatch.elapsed,
    metadata: {
      'endpoint': '/api/data',
      'success': false,
      'error': e.toString(),
    },
  );
}
```

---

## Step 4: Update Critical Sections

### In Authentication Flow

```dart
// lib/core/auth/authentication_repository.dart

class AuthenticationRepository {
  Future<void> login(String email, String password) async {
    try {
      final user = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      // Set user context for error monitoring
      ErrorMonitoringService().setUserId(user.user!.uid);
      
      await ErrorMonitoringService().logUserAction('login_success');
    } catch (e, stackTrace) {
      await ErrorMonitoringService().logError(
        'Login failed',
        error: e,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        customData: {'email': email},
      );
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      ErrorMonitoringService().clearUserId();
      await ErrorMonitoringService().logUserAction('logout');
      await _firebaseAuth.signOut();
    } catch (e, stackTrace) {
      await ErrorMonitoringService().logError(
        'Logout failed',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
```

### In API Calls

```dart
// lib/data/services/window_mesh_api_client.dart

class WindowMeshApiClient {
  Future<List<Estimate>> fetchEstimates() async {
    final stopwatch = Stopwatch()..start();
    
    try {
      final response = await httpClient.get('/api/estimates');
      stopwatch.stop();
      
      await ErrorMonitoringService().logPerformanceMetric(
        'fetch_estimates',
        stopwatch.elapsed,
        metadata: {'endpoint': '/api/estimates'},
      );
      
      return parseEstimates(response);
    } catch (e, stackTrace) {
      stopwatch.stop();
      
      await ErrorMonitoringService().logError(
        'Failed to fetch estimates',
        error: e,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        customData: {
          'endpoint': '/api/estimates',
          'duration_ms': stopwatch.elapsedMilliseconds,
        },
      );
      rethrow;
    }
  }
}
```

### In Payment Processing

```dart
// When processing payments
try {
  final result = await paymentService.processPayment(amount, cardToken);
  
  await ErrorMonitoringService().logEvent(
    'payment_processed',
    severity: EventSeverity.info,
    data: {
      'amount': amount,
      'status': 'success',
    },
  );
} catch (e) {
  await ErrorMonitoringService().logSecurityEvent(
    SecurityEventType.suspiciousActivity,
    details: {
      'event': 'payment_failed',
      'amount': amount,
      'error': e.toString(),
    },
  );
}
```

---

## Step 5: Update Configuration Files

### Update AndroidManifest.xml

Already updated in previous changes. Verify:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
```

### Update Info.plist

Already updated. Verify:

```xml
<key>NSLocalNetworkUsageDescription</key>
<string>This app uses network to report errors</string>
<key>NSBonjourServiceTypes</key>
<array>
  <string>_http._tcp</string>
  <string>_https._tcp</string>
</array>
```

---

## Step 6: Testing Locally

### Run with Dev Servers

```bash
# Terminal 1: Start backend
cd security-monitoring-bridge/apps/backend
npm run dev

# Terminal 2: Start dashboard
cd security-monitoring-bridge/apps/dashboard
npm run dev

# Terminal 3: Run homeowner app
cd apps/homeowner-app
flutter run -d iphone  # or android

# Terminal 4: Run fabricator app (optional)
cd apps/fabricator-app
flutter run -d iphone  # or android
```

### Test Error Logging

1. **Trigger an error** in the app
2. **Check backend logs** at `http://localhost:8080/health`
3. **View in dashboard** at `http://localhost:3000`

---

## Step 7: Deploy Mobile Apps

### iOS

```bash
cd apps/homeowner-app
flutter build ios --release
# Upload to App Store or TestFlight
```

### Android

```bash
cd apps/homeowner-app
flutter build appbundle --release
# Upload to Google Play
```

---

## Step 8: Monitor in Production

Once deployed:

1. **Access Dashboard**: https://monitoring-bridge.vercel.app
2. **View Real-time Errors**: Monitor error feed
3. **Check Analytics**: View crash rate, affected users, etc.
4. **Receive Alerts**: Gmail alerts for critical errors

---

## Environment Variables

Update with your backend URL after deployment:

```dart
// lib/config/monitoring_config.dart
const String BACKEND_URL = 'https://monitoring-backend-xxxxx.run.app';
const String API_KEY = 'your-api-key';
```

---

## Troubleshooting

### SDK Not Logging Errors

1. Check backend URL is correct
2. Verify API key matches
3. Check network connectivity
4. Review logs in dashboard

### High Memory Usage

1. Review error logging frequency
2. Check for unbounded custom data
3. Verify cleanup is working

### Crashes Not Appearing

1. Ensure SDK is initialized before errors occur
2. Check device connectivity
3. Verify Firestore rules allow writes

---

## Security Best Practices

1. ✅ Rotate API keys regularly
2. ✅ Don't log sensitive data (passwords, tokens)
3. ✅ Use HTTPS only
4. ✅ Enable request signing
5. ✅ Monitor suspicious activity
6. ✅ Review audit logs

---

## Next Steps

1. ✅ Integrate SDK into both apps
2. ✅ Test locally with dev servers
3. ✅ Deploy backend to Cloud Run
4. ✅ Deploy dashboard to Vercel
5. ✅ Deploy mobile apps to stores
6. ✅ Monitor production errors

---

**Integration Complete!** 🚀

Your apps now have comprehensive error monitoring!

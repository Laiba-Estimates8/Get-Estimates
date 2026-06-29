import 'dart:async';
import 'dart:developer' as developer;

import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

const bool _kEnableDebugAppCheck = bool.fromEnvironment(
  'ENABLE_DEBUG_APP_CHECK',
  defaultValue: false,
);
const bool _kPhoneAuthDebugBypass = bool.fromEnvironment(
  'PHONE_AUTH_DEBUG_BYPASS',
  defaultValue: false,
);

bool _isBenignNetworkAsyncError(Object error) {
  final s = error.toString().toLowerCase();
  return s.contains('httpexception') ||
      s.contains('clientexception') ||
      s.contains('socketexception') ||
      s.contains('failed host lookup') ||
      s.contains('connection reset') ||
      s.contains('connection refused') ||
      s.contains('connection closed') ||
      s.contains('connection aborted') ||
      s.contains('broken pipe') ||
      s.contains('connection timed out') ||
      s.contains('handshake exception');
}

bool _isTransientFirebaseInitError(Object error) {
  return _isBenignNetworkAsyncError(error);
}

Future<void> _firebaseInitializeWithRetry() async {
  const maxAttempts = 3;
  for (var attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return;
    } catch (e) {
      if (attempt == maxAttempts || !_isTransientFirebaseInitError(e)) {
        rethrow;
      }
      await Future<void>.delayed(Duration(milliseconds: 350 * attempt));
    }
  }
}

// Future<void> _activateAppCheck() async {
//   if (kDebugMode && !_kEnableDebugAppCheck) {
//     appDebugLog(
//       '[FirebaseInitializer] App Check skipped in debug. '
//       'Pass --dart-define=ENABLE_DEBUG_APP_CHECK=true to re-enable it.',
//     );
//     return;
//   }

//   try {
//     await FirebaseAppCheck.instance.activate(
//       providerAndroid: kDebugMode
//           ? const AndroidDebugProvider()
//           : const AndroidPlayIntegrityProvider(),
//       providerApple: const AppleDeviceCheckProvider(),
//     );

//     appDebugLog('[FirebaseInitializer] App Check activated.');
//   } catch (e, st) {
//     appDebugLog('[FirebaseInitializer] App Check activation failed: $e');
//     appDebugStack(stackTrace: st);
//     await _reportMonitoringError(
//       'Firebase App Check activation failed',
//       error: e,
//       stackTrace: st,
//       severity: ErrorSeverity.high,
//       errorType: 'FirebaseAppCheckActivationError',
//     );
//   }
// }

bool _isBenignNetworkImageFlutterError(FlutterErrorDetails details) {
  if (_isBenignNetworkAsyncError(details.exception)) return true;
  final summaryLower = details.summary.toString().toLowerCase();
  return summaryLower.contains('networkimage') ||
      summaryLower.contains('image resource service') ||
      summaryLower.contains('imagestream');
}

Future<void> _reportMonitoringError(
  String message, {
  Object? error,
  StackTrace? stackTrace,
  ErrorSeverity severity = ErrorSeverity.medium,
  String? errorType,
  Map<String, dynamic>? customData,
}) async {
  try {
    await ErrorMonitoringService().logError(
      message,
      error: error,
      stackTrace: stackTrace,
      severity: severity,
      errorType: errorType,
      customData: customData,
    );
  } catch (monitoringError, monitoringStackTrace) {
    appDebugLog(
      '[FirebaseInitializer] Monitoring report failed: $monitoringError',
    );
    appDebugStack(stackTrace: monitoringStackTrace);
  }
}

class FirebaseInitializer {
  static bool get isSupportedPlatform =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static final Completer<void> _readyCompleter = Completer<void>();
  static bool _coreInitialized = false;
  static bool _servicesInitialized = false;

  /// Phase 2.3: completes when [Firebase.initializeApp] has been attempted
  /// (success OR permanent failure). Startup paths that read [FirebaseAuth]
  /// must await this before touching [FirebaseAuth.instance]. The completer
  /// always completes (never throws) so awaiters never deadlock; downstream
  /// code keeps its own try/catch around [FirebaseAuth] reads for the
  /// permanent-failure case.
  static Future<void> get firebaseReady => _readyCompleter.future;

  /// Phase 2.1: Lightweight Firebase init called from `main()` before
  /// `runApp()`. Idempotent. Always completes [firebaseReady] before
  /// returning so the app can still launch when Firebase init permanently
  /// fails (e.g. offline first-launch).
  static Future<void> initializeCore() async {
    if (!isSupportedPlatform) {
      if (!_readyCompleter.isCompleted) _readyCompleter.complete();
      return;
    }
    if (_coreInitialized) return;
    try {
      await _firebaseInitializeWithRetry();
      // await _activateAppCheck();
      _coreInitialized = true;
    } catch (e, st) {
      appDebugLog(
        '[FirebaseInitializer] initializeCore failed (non-fatal): $e',
      );
      appDebugStack(stackTrace: st);
      await _reportMonitoringError(
        'Firebase core initialization failed',
        error: e,
        stackTrace: st,
        severity: ErrorSeverity.high,
        errorType: 'FirebaseInitializeCoreError',
      );
    } finally {
      if (!_readyCompleter.isCompleted) _readyCompleter.complete();
    }
  }

  static Future<void> initialize() async {
    if (!isSupportedPlatform) return;

    // Phase 2.1: ensure core is initialized (no-op when main() already did it,
    // e.g. covers tests / alternate entry points).
    if (!_coreInitialized) {
      await initializeCore();
    }
    // If core init permanently failed there is nothing the services chain
    // below can do; bail without marking _servicesInitialized so a future
    // retry can still run.
    if (!_coreInitialized) return;
    if (_servicesInitialized) return;
    _servicesInitialized = true;

    // App Check is now activated in initializeCore() before runApp()
    // so it's ready immediately when Firebase services need it.

    // Android phone auth: never set [appVerificationDisabledForTesting] to true for real numbers.
    // That mode is for Firebase test phone numbers only.
    // Store builds: [forceRecaptchaFlow] false so Play Integrity silent verification is preferred;
    // reCAPTCHA browser flow remains a fallback via MainActivity intent handling.
    // Debug builds: allow opting out of reCAPTCHA for Firebase test numbers only.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final usePhoneAuthDebugBypass = kDebugMode && _kPhoneAuthDebugBypass;
      try {
        await FirebaseAuth.instance.setSettings(
          appVerificationDisabledForTesting: usePhoneAuthDebugBypass,
          forceRecaptchaFlow: kDebugMode && !usePhoneAuthDebugBypass,
        );
        appDebugLog(
          '[FirebaseInitializer] FirebaseAuth settings applied: '
          'appVerificationDisabledForTesting=$usePhoneAuthDebugBypass '
          'forceRecaptchaFlow=${kDebugMode && !usePhoneAuthDebugBypass} '
          'platform=${defaultTargetPlatform.name}',
        );
        if (usePhoneAuthDebugBypass) {
          appDebugLog(
            '[FirebaseInitializer] PHONE_AUTH_DEBUG_BYPASS enabled. '
            'Use Firebase test phone numbers only; real numbers will not verify in this mode.',
          );
        }
      } catch (e, st) {
        appDebugLog('FirebaseAuth.setSettings failed: $e');
        appDebugStack(stackTrace: st);
        await _reportMonitoringError(
          'FirebaseAuth.setSettings failed',
          error: e,
          stackTrace: st,
          severity: ErrorSeverity.medium,
          errorType: 'FirebaseAuthSettingsError',
        );
      }
    }

    // iOS Phone Auth: silent verification uses APNs (upload .p8 key in Firebase Console ->
    // Project settings -> Cloud Messaging -> Apple app configuration). [initializeRecaptchaConfig]
    // loads RecaptchaEnterprise as fallback when silent verification is unavailable.
    // The reCAPTCHA Enterprise key is automatically configured from GoogleService-Info.plist.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        await FirebaseAuth.instance.initializeRecaptchaConfig();
        appDebugLog(
          '[FirebaseInitializer] iOS initializeRecaptchaConfig completed successfully.',
        );
      } catch (e, st) {
        appDebugLog(
          '[FirebaseInitializer] iOS initializeRecaptchaConfig FAILED: $e',
        );
        if (kDebugMode) {
          developer.log(
            'initializeRecaptchaConfig failed',
            name: 'FirebaseInitializer',
            error: e,
            stackTrace: st,
          );
        }
        appDebugStack(stackTrace: st);
        await _reportMonitoringError(
          'FirebaseAuth.initializeRecaptchaConfig failed',
          error: e,
          stackTrace: st,
          severity: ErrorSeverity.high,
          errorType: 'FirebaseRecaptchaConfigError',
        );
        if (!kDebugMode) {
          await FirebaseCrashlytics.instance.recordError(
            e,
            st,
            fatal: false,
            reason: 'FirebaseAuth.initializeRecaptchaConfig failed (iOS)',
          );
        }
      }
    }

    try {
      await FirebaseFirestore.instance.enableNetwork();
    } catch (e, st) {
      appDebugLog('FirebaseFirestore.enableNetwork: $e');
      appDebugStack(stackTrace: st);
      await _reportMonitoringError(
        'FirebaseFirestore.enableNetwork failed',
        error: e,
        stackTrace: st,
        severity: ErrorSeverity.medium,
        errorType: 'FirebaseFirestoreEnableNetworkError',
      );
    }

    // NotificationService initialization (which requests notification
    // permissions) is intentionally deferred until after the native splash is
    // handed off to Flutter so the permission prompt doesn't appear before
    // the splash. See SplashPage where NotificationService is initialized
    // and runtime permissions are requested.

    // Keep debug workflow smooth; report fatal errors in profile/release.
    // Network/image load failures are common and must not count as app crashes.
    if (!kDebugMode) {
      final previousFlutterOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        if (_isBenignNetworkImageFlutterError(details)) {
          FirebaseCrashlytics.instance.recordError(
            details.exception,
            details.stack ?? StackTrace.current,
            reason: details.summary.toString(),
            fatal: false,
          );
          previousFlutterOnError?.call(details);
          return;
        }
        FirebaseCrashlytics.instance.recordFlutterFatalError(details);
        previousFlutterOnError?.call(details);
      };

      final previousPlatformOnError = PlatformDispatcher.instance.onError;
      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        final previousHandled =
            previousPlatformOnError?.call(error, stack) ?? false;
        if (_isBenignNetworkAsyncError(error)) {
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
          return previousHandled || true;
        }
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return previousHandled || true;
      };
    }

    // Do not attempt to mutate admin-owned app_config documents from the
    // homeowner client. Reads can fall back to local defaults when rules
    // deny access, but writes should stay on admin/backend paths only.
  }
}

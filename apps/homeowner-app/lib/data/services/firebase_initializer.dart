import 'dart:developer' as developer;

import 'package:app/firebase_options.dart';
import 'package:app/data/services/home_owner_category_backend_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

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

Future<void> _activateAppCheck() async {
  try {
    await FirebaseAppCheck.instance.activate(
      // Debug: register the printed debug token in Firebase Console → App Check.
      // Release/profile: Play Integrity (Android) and App Attest + Device Check (iOS).
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
    debugPrint('[FirebaseInitializer] App Check activated.');
  } catch (e, st) {
    debugPrint('[FirebaseInitializer] App Check activation failed: $e');
    debugPrintStack(stackTrace: st);
    if (!kDebugMode) {
      await FirebaseCrashlytics.instance.recordError(
        e,
        st,
        fatal: false,
        reason: 'FirebaseAppCheck.activate failed',
      );
    }
  }
}

bool _isBenignNetworkImageFlutterError(FlutterErrorDetails details) {
  if (_isBenignNetworkAsyncError(details.exception)) return true;
  final summaryLower = details.summary.toString().toLowerCase();
  return summaryLower.contains('networkimage') ||
      summaryLower.contains('image resource service') ||
      summaryLower.contains('imagestream');
}

class FirebaseInitializer {
  static bool get isSupportedPlatform =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static Future<void> initialize() async {
    if (!isSupportedPlatform) return;
    if (Firebase.apps.isNotEmpty) return;

    await _firebaseInitializeWithRetry();

    // Before Auth, Firestore, Storage, etc. — required for Play Integrity / App Attest.
    await _activateAppCheck();

    // Android phone auth: never set [appVerificationDisabledForTesting] to true for real numbers—
    // that mode is for Firebase *test* phone numbers only.
    // Store builds: [forceRecaptchaFlow] false so Play Integrity silent verification is preferred;
    // reCAPTCHA browser flow remains a fallback via MainActivity intent handling.
    // Debug only: force visible reCAPTCHA when Play Integrity / emulators cannot attest.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await FirebaseAuth.instance.setSettings(
          appVerificationDisabledForTesting: false,
          forceRecaptchaFlow: kDebugMode,
        );
      } catch (e, st) {
        debugPrint('FirebaseAuth.setSettings failed: $e');
        debugPrintStack(stackTrace: st);
      }
    }

    // iOS Phone Auth: silent verification uses APNs (upload .p8 key in Firebase Console →
    // Project settings → Cloud Messaging → Apple app configuration). [initializeRecaptchaConfig]
    // loads RecaptchaEnterprise as fallback when silent verification is unavailable.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        await FirebaseAuth.instance.initializeRecaptchaConfig();
        debugPrint(
          '[FirebaseInitializer] iOS initializeRecaptchaConfig completed successfully.',
        );
      } catch (e, st) {
        debugPrint(
          '[FirebaseInitializer] iOS initializeRecaptchaConfig FAILED: $e',
        );
        developer.log(
          'initializeRecaptchaConfig failed',
          name: 'FirebaseInitializer',
          error: e,
          stackTrace: st,
        );
        debugPrintStack(stackTrace: st);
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
    } catch (e) {
      debugPrint('FirebaseFirestore.enableNetwork: $e');
    }

    // NotificationService initialization (which requests notification
    // permissions) is intentionally deferred until after the native splash is
    // handed off to Flutter so the permission prompt doesn't appear before
    // the splash. See SplashPage where NotificationService is initialized
    // and runtime permissions are requested.

    // Keep debug workflow smooth; report fatal errors in profile/release.
    // Network/image load failures are common and must not count as app crashes.
    if (!kDebugMode) {
      FlutterError.onError = (FlutterErrorDetails details) {
        if (_isBenignNetworkImageFlutterError(details)) {
          FirebaseCrashlytics.instance.recordError(
            details.exception,
            details.stack ?? StackTrace.current,
            reason: details.summary.toString(),
            fatal: false,
          );
          return;
        }
        FirebaseCrashlytics.instance.recordFlutterFatalError(details);
      };

      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        if (_isBenignNetworkAsyncError(error)) {
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
          return true;
        }
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }

    // Seed centralized category/tags config for backend if not present yet.
    try {
      await HomeOwnerCategoryBackendService().seedDefaultsIfMissing();
      await HomeOwnerCategoryBackendService().ensureAdminTagManagementBlock();
    } catch (_) {
      // Non-blocking: app should continue even if backend seed is denied/unavailable.
    }
  }
}

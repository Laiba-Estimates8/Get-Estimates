import 'dart:developer' as developer;

import 'package:app/core/services/notification_service.dart';
import 'package:app/firebase_options.dart';
import 'package:app/data/services/home_owner_category_backend_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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

    try {
      await FirebaseFirestore.instance.enableNetwork();
    } catch (e) {
      debugPrint('FirebaseFirestore.enableNetwork: $e');
    }

    // Android phone auth: never set [appVerificationDisabledForTesting] to true for real numbers—
    // that mode is for Firebase *test* phone numbers only. Using it with real SMS + reCAPTCHA
    // commonly yields "reCAPTCHA token is missing" because verification is short-circuited.
    // Keep [forceRecaptchaFlow] on so the browser / reCAPTCHA step runs and returns a token.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await FirebaseAuth.instance.setSettings(
          appVerificationDisabledForTesting: false,
          forceRecaptchaFlow: true,
        );
      } catch (e, st) {
        debugPrint('FirebaseAuth.setSettings failed: $e');
        debugPrintStack(stackTrace: st);
      }
    }

    // iOS Phone Auth: STEP 1 diagnostics — if this fails, Phone Auth often returns "internal error".
    // See Xcode console for success vs FAILED before the user reaches the phone screen.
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
      await NotificationService.instance.initialize();
    } catch (e, st) {
      debugPrint('NotificationService initialization failed: $e');
      debugPrintStack(stackTrace: st);
    }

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
          FirebaseCrashlytics.instance.recordError(
            error,
            stack,
            fatal: false,
          );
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

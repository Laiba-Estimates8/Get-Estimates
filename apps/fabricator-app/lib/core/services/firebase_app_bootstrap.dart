import 'dart:async';

import 'package:app/core/config/data/datasources/fabricator_category_remote_data_source.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/firebase_options.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

enum FirebaseBootstrapStatus {
  notStarted,
  initializing,
  ready,
  unsupported,
  failed,
}

class FirebaseBootstrapException implements Exception {
  const FirebaseBootstrapException(this.code);

  final String code;
}

class FirebaseAppBootstrap {
  FirebaseAppBootstrap._();

  static const bool _kPhoneAuthDebugBypass = bool.fromEnvironment(
    'PHONE_AUTH_DEBUG_BYPASS',
    defaultValue: false,
  );
  static const bool _kPhoneAuthForceRecaptcha = bool.fromEnvironment(
    'PHONE_AUTH_FORCE_RECAPTCHA',
    defaultValue: false,
  );
  static const String _kAppCheckDebugToken = String.fromEnvironment(
    'FIREBASE_APP_CHECK_DEBUG_TOKEN',
  );

  static Completer<void> _firebaseReadyCompleter = Completer<void>();
  static FirebaseBootstrapStatus _status = FirebaseBootstrapStatus.notStarted;
  static String? _failureCode;

  static bool get isSupportedPlatform =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static Future<void> get firebaseReady => _firebaseReadyCompleter.future;
  static FirebaseBootstrapStatus get status => _status;
  static String? get failureCode => _failureCode;

  static Future<void> initialize() async {
    if (_status == FirebaseBootstrapStatus.initializing) {
      return firebaseReady;
    }
    if (_status == FirebaseBootstrapStatus.ready ||
        _status == FirebaseBootstrapStatus.unsupported) {
      return;
    }
    _status = FirebaseBootstrapStatus.initializing;
    _failureCode = null;
    if (!isSupportedPlatform) {
      _status = FirebaseBootstrapStatus.unsupported;
      if (!_firebaseReadyCompleter.isCompleted) {
        _firebaseReadyCompleter.complete();
      }
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );

        await FirebaseAppCheck.instance.activate(
          providerAndroid: kDebugMode
              ? AndroidDebugProvider(
                  debugToken: _kAppCheckDebugToken.isEmpty
                      ? null
                      : _kAppCheckDebugToken,
                )
              : const AndroidPlayIntegrityProvider(),
          providerApple: kDebugMode
              ? const AppleDebugProvider()
              : const AppleAppAttestWithDeviceCheckFallbackProvider(),
        );
        if (kDebugMode) {
          unawaited(_warmUpAppCheckDebugToken());
        }

        if (!kDebugMode) {
          FlutterError.onError =
              FirebaseCrashlytics.instance.recordFlutterFatalError;
        }

        unawaited(
          FabricatorCategoryRemoteDataSource()
              .ensureSeeded()
              .timeout(const Duration(seconds: 5))
              .catchError((_) {
                // Category seeding is optional and must not block startup.
              }),
        );
      }

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final usePhoneAuthDebugBypass = kDebugMode && _kPhoneAuthDebugBypass;
        try {
          await FirebaseAuth.instance.setSettings(
            appVerificationDisabledForTesting: usePhoneAuthDebugBypass,
            // Let Android use Play Integrity/SafetyNet normally. Forcing the
            // reCAPTCHA fallback on every debug build can produce a missing
            // reCAPTCHA token even when the Firebase SHA fingerprints match.
            forceRecaptchaFlow:
                kDebugMode &&
                !usePhoneAuthDebugBypass &&
                _kPhoneAuthForceRecaptcha,
          );
          appDebugLog(
            '[FirebaseAppBootstrap] FirebaseAuth settings applied: '
            'appVerificationDisabledForTesting=$usePhoneAuthDebugBypass '
            'forceRecaptchaFlow=${kDebugMode && !usePhoneAuthDebugBypass && _kPhoneAuthForceRecaptcha} '
            'platform=${defaultTargetPlatform.name}',
          );
        } catch (_) {
          appDebugLog('[FirebaseAppBootstrap] FirebaseAuth settings failed.');
        }
      }

      _status = FirebaseBootstrapStatus.ready;
    } catch (error) {
      _status = FirebaseBootstrapStatus.failed;
      _failureCode = error is FirebaseException
          ? error.code
          : error.runtimeType.toString();
    } finally {
      if (!_firebaseReadyCompleter.isCompleted) {
        _firebaseReadyCompleter.complete();
      }
    }
  }

  static Future<void> retry() async {
    if (_status != FirebaseBootstrapStatus.failed) return initialize();
    _firebaseReadyCompleter = Completer<void>();
    _status = FirebaseBootstrapStatus.notStarted;
    await initialize();
  }

  static Future<void> _warmUpAppCheckDebugToken() async {
    try {
      await FirebaseAppCheck.instance.getToken(true);
      appDebugLog('[FirebaseAppBootstrap] Firebase App Check token is ready.');
    } catch (_) {
      // The native debug provider prints its one-time token. Register that
      // token in Firebase Console before testing protected callable functions.
      appDebugLog(
        '[FirebaseAppBootstrap] Firebase App Check debug token needs registration.',
      );
    }
  }
}

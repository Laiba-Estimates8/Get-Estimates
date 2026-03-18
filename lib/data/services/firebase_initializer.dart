import 'package:app/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

class FirebaseInitializer {
  static bool get _firebaseFeatureEnabled {
    const enabledInRelease = bool.fromEnvironment(
      'ENABLE_FIREBASE',
      defaultValue: false,
    );
    const enabledInDebug = bool.fromEnvironment(
      'ENABLE_FIREBASE_IN_DEBUG',
      defaultValue: false,
    );
    return kReleaseMode ? enabledInRelease : enabledInDebug;
  }

  static bool get isSupportedPlatform =>
      defaultTargetPlatform != TargetPlatform.windows &&
      _firebaseFeatureEnabled;

  static Future<void> initialize() async {
    if (!isSupportedPlatform) return;

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  }
}

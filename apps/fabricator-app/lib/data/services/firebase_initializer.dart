import 'package:app/firebase_options.dart';
import 'package:app/data/services/fabricator_category_backend_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

class FirebaseInitializer {
  static final Completer<void> _firebaseReadyCompleter = Completer<void>();

  static bool get isSupportedPlatform =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static Future<void> get firebaseReady => _firebaseReadyCompleter.future;

  static Future<void> initialize() async {
    if (!isSupportedPlatform) {
      if (!_firebaseReadyCompleter.isCompleted) {
        _firebaseReadyCompleter.complete();
      }
      return;
    }
    if (Firebase.apps.isNotEmpty) {
      if (!_firebaseReadyCompleter.isCompleted) {
        _firebaseReadyCompleter.complete();
      }
      return;
    }

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Keep debug workflow smooth; report fatal errors in profile/release.
    if (!kDebugMode) {
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
    }

    // Seed centralized category/tags config for backend if not present yet.
    try {
      await FabricatorCategoryBackendService().seedDefaultsIfMissing();
      await FabricatorCategoryBackendService().ensureAdminTagManagementBlock();
    } catch (_) {
      // Non-blocking: app should continue even if backend seed is denied/unavailable.
    }

    if (!_firebaseReadyCompleter.isCompleted) {
      _firebaseReadyCompleter.complete();
    }
  }
}

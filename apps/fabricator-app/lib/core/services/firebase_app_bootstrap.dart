import 'dart:async';

import 'package:app/core/config/data/datasources/fabricator_category_remote_data_source.dart';
import 'package:app/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

class FirebaseAppBootstrap {
  FirebaseAppBootstrap._();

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

    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      if (!kDebugMode) {
        FlutterError.onError =
            FirebaseCrashlytics.instance.recordFlutterFatalError;
      }

      try {
        await FabricatorCategoryRemoteDataSource().ensureSeeded();
      } catch (_) {
        // Non-blocking: app startup should continue even if seeding is denied.
      }
    }

    if (!_firebaseReadyCompleter.isCompleted) {
      _firebaseReadyCompleter.complete();
    }
  }
}

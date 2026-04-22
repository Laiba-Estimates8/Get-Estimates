// Global nav feel: [AppTheme.lightTheme] sets [PageTransitionsTheme] (fade, no
// slide for Android/iOS). [AppRouter.onGenerateRoute] uses a ~180ms [FadeTransition].
// See lib/core/theme/app_theme.dart and lib/app/router/app_router.dart.
import 'package:app/app/app.dart';
import 'package:app/core/home_owner/design_wishlist.dart';
import 'package:app/core/home_owner/embedded_svg_warmup.dart';
import 'package:app/core/services/notification_service.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/data/services/firebase_initializer.dart';
import 'dart:async' show unawaited;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FirebaseMessaging.onBackgroundMessage(
    homeownerFirebaseMessagingBackgroundHandler,
  );
  await LocalStorageService.instance.ensureInitialized();
  try {
    await FirebaseInitializer.initialize();
    DesignWishlist.instance.ensureFirebaseSyncStarted();
  } catch (error, stackTrace) {
    debugPrint('Firebase initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
  runApp(
    ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      child: const MyApp(),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(warmEmbeddedSvgsForHomeOwnerShell());
  });
}

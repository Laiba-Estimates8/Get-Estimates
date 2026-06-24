// Global nav: [AppRouter.onGenerateRoute] uses zero-duration transitions so
// [pushNamed] screens open on the first frame. [AppTheme] [PageTransitionsTheme]
// applies if any route uses theme-driven transitions. See app_router.dart.
import 'package:app/app/app.dart';
import 'package:app/core/home_owner/cart_store.dart';
import 'package:app/core/home_owner/design_wishlist.dart';
import 'package:app/core/home_owner/saved_payment_card_store.dart';
import 'package:app/core/home_owner/user_purchased_assets_store.dart';
import 'package:app/core/home_owner/embedded_svg_warmup.dart';
import 'package:app/core/auth/retired_quick_sign_in_cleanup.dart';
import 'package:app/core/services/notification_service.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/data/services/firebase_initializer.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'dart:async' show unawaited;
import 'dart:ui';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  // Keep white native splash visible until SplashPage removes it (typewriter).
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  // Let Flutter draw from the first pixel under the notch / status bar. Without this,
  // iOS can keep a system-colored band above content even when the hero is full-bleed.
  if (!kIsWeb) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  if (!kIsWeb) {
    // Default before first [ResponsivePage]: white status icons for dark/photo heroes.
    // Aligned with [SystemUiOverlayStyle.light] in package:flutter/services/system_chrome.dart.
    // Per-route [AnnotatedRegion] in [ResponsivePage] overrides.
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarIconBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarContrastEnforced: false,
      ),
    );
  }
  // Phase 2.1: deterministic Firebase init so `FirebaseAuth.instance` is
  // available the moment the first frame paints. The native white splash
  // remains visible during this await (via `FlutterNativeSplash.preserve`
  // above), so the user perceives no delay. Heavy work (App Check,
  // Firestore enableNetwork, seed) stays deferred via
  // `_startBackgroundInitialization()` below. Failures are non-fatal —
  // `initializeCore()` always completes `firebaseReady` so the app can
  // launch in a degraded mode if init permanently fails.
  await FirebaseInitializer.initializeCore();
  await LocalStorageService.instance.ensureInitialized();
  await AppThemeController.instance.ensureInitialized();
  _configureErrorHandlers();
  // Phase 2.2: FCM background handler must be registered AFTER
  // `Firebase.initializeApp()` has resolved.
  FirebaseMessaging.onBackgroundMessage(
    homeownerFirebaseMessagingBackgroundHandler,
  );
  // Defer heavy initializations until after the first Flutter frame so the
  // native splash hands off to the Flutter typewriter animation without
  // being blocked by I/O or network work.
  runApp(
    ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      child: const MyApp(),
    ),
  );
  const initialRouteOverride = String.fromEnvironment('INITIAL_ROUTE');
  if (initialRouteOverride.isNotEmpty && initialRouteOverride != '/') {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(warmEmbeddedSvgsForHomeOwnerShell());
    unawaited(FirestoreImagePrecache.warmGalleryForSignedInUser());
    unawaited(_initializeErrorMonitoring(appName: 'GetEstimates-Homeowner'));
    unawaited(RetiredQuickSignInCleanup.run());
  });

  // Start heavy async initialization in background after the first frame.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_startBackgroundInitialization());
  });
}

void _configureErrorHandlers() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    unawaited(
      ErrorMonitoringService().logError(
        details.exceptionAsString(),
        error: details.exception,
        stackTrace: details.stack,
        severity: ErrorSeverity.high,
        errorType: 'FlutterError',
      ),
    );
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    unawaited(
      ErrorMonitoringService().logError(
        error.toString(),
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.critical,
        errorType: 'UncaughtPlatformError',
      ),
    );
    return false;
  };
}

Future<void> _initializeErrorMonitoring({required String appName}) async {
  final packageInfo = await PackageInfo.fromPlatform();
  final version = packageInfo.buildNumber.isEmpty
      ? packageInfo.version
      : '${packageInfo.version}+${packageInfo.buildNumber}';

  await ErrorMonitoringService().init(
    apiUrl: 'https://monitoring-backend-420021739984.us-central1.run.app',
    apiKey: 'monitoring-sdk-default-key-change-in-production',
    appName: appName,
    appVersion: version,
  );
}

/// Performs longer-running startup work without blocking the UI first frame.
Future<void> _startBackgroundInitialization() async {
  try {
    await CartStore.instance.ensureLoaded();
    try {
      await FirebaseInitializer.initialize();
      DesignWishlist.instance.ensureFirebaseSyncStarted();
      PurchasedAssetsStore.instance.ensureFirebaseSyncStarted();
      SavedPaymentCardStore.instance.ensureFirebaseSyncStarted();
    } catch (error, stackTrace) {
      debugPrint('Firebase initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  } catch (e, st) {
    debugPrint('Background initialization failed: $e');
    debugPrintStack(stackTrace: st);
  }
}

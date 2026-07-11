// Global nav: homeowner routes run through [AppRouter] and GoRouter-backed
// zero-duration page transitions so route changes paint on the first frame.
// [AppTheme] [PageTransitionsTheme] still applies to any explicit route that
// opts into theme-driven transitions. See app_router.dart.
import 'package:app/app/app.dart';
import 'package:app/features/checkout/data/stores/cart_store.dart';
import 'package:app/features/checkout/data/stores/saved_payment_card_store.dart';
import 'package:app/features/checkout/data/stores/user_purchased_assets_store.dart';
import 'package:app/core/persistence/homeowner_offline_bootstrap.dart';
import 'package:app/shared/widgets/embedded_svg_warmup.dart';
import 'package:app/features/auth/data/support/retired_quick_sign_in_cleanup.dart';
import 'package:app/core/services/notification_service.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/core/services/firebase_initializer.dart';
import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_image_warmup.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';
import 'package:app/features/messaging/data/repositories/homeowner_messaging_center.dart';
import 'package:app/features/notifications/application/homeowner_notification_navigation.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'dart:async';
import 'dart:ui';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

const String _kMonitoringApiUrl = String.fromEnvironment(
  'MONITORING_API_URL',
  defaultValue: '',
);
const String _kMonitoringApiKey = String.fromEnvironment(
  'MONITORING_API_KEY',
  defaultValue: '',
);
const String _kMonitoringDebugFallbackApiUrl =
    'https://monitoring-backend-420021739984.us-central1.run.app';
const String _kMonitoringPlaceholderApiKey =
    'monitoring-sdk-default-key-change-in-production';

bool _errorMonitoringEnabled = false;

Future<void> main() async {
  await runZonedGuarded(
    () async {
      final startupTraceId = HomeownerLogger.ensureTraceId('startup');
      HomeownerLogger.info('startup_main_begin', {
        'feature': 'startup',
        'route': 'main',
        'traceId': startupTraceId,
      });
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
      await HomeownerOfflineBootstrap.instance.ensureInitialized();
      await AppThemeController.instance.ensureInitialized();
      HomeownerLogger.info('startup_core_ready', {
        'feature': 'startup',
        'route': 'main',
        'traceId': startupTraceId,
      });
      await _initializeErrorMonitoring(appName: 'GetEstimates-Homeowner');
      _configureErrorHandlers();
      NotificationService.instance.configureHomeownerHooks(
        routeFromPayload: navigateFromHomeOwnerNotificationPayload,
        ensureMessagingCenterStarted: () {
          HomeownerMessagingCenter.instance.ensureStarted();
        },
      );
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
        unawaited(warmInspirationGalleryForSignedInUser());
        unawaited(RetiredQuickSignInCleanup.run());
      });

      // Start heavy async initialization in background after the first frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_startBackgroundInitialization());
      });
    },
    (error, stackTrace) {
      HomeownerLogger.error(
        'startup_runzoned_guarded_error',
        {
          'feature': 'startup',
          'route': 'main',
          'traceId': HomeownerLogger.ensureTraceId('startup'),
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      unawaited(
        _reportMonitoringError(
          'Uncaught zone error during app execution',
          error: error,
          stackTrace: stackTrace,
          severity: ErrorSeverity.critical,
          errorType: 'RunZonedGuardedError',
        ),
      );
    },
  );
}

void _configureErrorHandlers() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    unawaited(
      _reportMonitoringError(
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
      _reportMonitoringError(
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

Future<void> _reportMonitoringError(
  String message, {
  Object? error,
  StackTrace? stackTrace,
  ErrorSeverity severity = ErrorSeverity.medium,
  String? errorType,
  Map<String, dynamic>? customData,
}) async {
  if (!_errorMonitoringEnabled) {
    return;
  }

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
    HomeownerLogger.error(
      'startup_monitoring_report_failed',
      {
        'feature': 'startup',
        'route': 'main',
        'traceId': HomeownerLogger.ensureTraceId('startup'),
        'errorType': monitoringError.runtimeType.toString(),
      },
      error: monitoringError,
      stackTrace: monitoringStackTrace,
    );
  }
}

Future<void> _initializeErrorMonitoring({required String appName}) async {
  final apiKey = _kMonitoringApiKey.trim();
  final apiUrl = _resolvedMonitoringApiUrl();
  final hasPlaceholderKey = apiKey == _kMonitoringPlaceholderApiKey;

  if (apiUrl.isEmpty || apiKey.isEmpty || hasPlaceholderKey) {
    HomeownerLogger.warning('startup_monitoring_disabled', {
      'feature': 'startup',
      'route': 'main',
      'traceId': HomeownerLogger.ensureTraceId('startup'),
      'hasApiUrl': apiUrl.isNotEmpty,
      'hasApiKey': apiKey.isNotEmpty,
      'hasPlaceholderKey': hasPlaceholderKey,
      'debugMode': kDebugMode,
    });
    _errorMonitoringEnabled = false;
    return;
  }

  final packageInfo = await PackageInfo.fromPlatform();
  final version = packageInfo.buildNumber.isEmpty
      ? packageInfo.version
      : '${packageInfo.version}+${packageInfo.buildNumber}';

  await ErrorMonitoringService().init(
    apiUrl: apiUrl,
    apiKey: apiKey,
    appName: appName,
    appVersion: version,
  );
  _errorMonitoringEnabled = true;
  HomeownerLogger.info('startup_monitoring_initialized', {
    'feature': 'startup',
    'route': 'main',
    'traceId': HomeownerLogger.ensureTraceId('startup'),
    'appVersion': version,
  });
}

String _resolvedMonitoringApiUrl() {
  final configured = _kMonitoringApiUrl.trim();
  if (configured.isNotEmpty) {
    return configured;
  }
  if (kDebugMode) {
    return _kMonitoringDebugFallbackApiUrl;
  }
  return '';
}

/// Performs longer-running startup work without blocking the UI first frame.
Future<void> _startBackgroundInitialization() async {
  final stopwatch = Stopwatch()..start();
  try {
    await CartStore.instance.ensureLoaded();
    try {
      await FirebaseInitializer.initialize();
      DesignWishlist.instance.ensureFirebaseSyncStarted();
      PurchasedAssetsStore.instance.ensureFirebaseSyncStarted();
      SavedPaymentCardStore.instance.ensureFirebaseSyncStarted();
      HomeownerLogger.info('startup_background_init_success', {
        'feature': 'startup',
        'route': 'main',
        'traceId': HomeownerLogger.ensureTraceId('startup'),
        'durationMs': stopwatch.elapsedMilliseconds,
      });
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'startup_background_firebase_init_failed',
        {
          'feature': 'startup',
          'route': 'main',
          'traceId': HomeownerLogger.ensureTraceId('startup'),
          'durationMs': stopwatch.elapsedMilliseconds,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      await _reportMonitoringError(
        'Background Firebase initialization failed',
        error: error,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        errorType: 'FirebaseBackgroundInitializationError',
      );
    }
  } catch (e, st) {
    HomeownerLogger.error(
      'startup_background_initialization_failed',
      {
        'feature': 'startup',
        'route': 'main',
        'traceId': HomeownerLogger.ensureTraceId('startup'),
        'durationMs': stopwatch.elapsedMilliseconds,
        'errorType': e.runtimeType.toString(),
      },
      error: e,
      stackTrace: st,
    );
    await _reportMonitoringError(
      'Background startup initialization failed',
      error: e,
      stackTrace: st,
      severity: ErrorSeverity.high,
      errorType: 'BackgroundInitializationError',
    );
  }
}

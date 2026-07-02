import 'dart:async' show unawaited;
import 'dart:ui';

import 'package:app/app/app.dart';
import 'package:app/app/bootstrap/firebase_app_bootstrap.dart';
import 'package:app/app/di/injection.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:package_info_plus/package_info_plus.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await FirebaseAppBootstrap.initialize();
  } catch (error, stackTrace) {
    debugPrint('Firebase initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  await configureDependencies();
  await _initializeErrorMonitoring(appName: 'GetEstimates-Fabricator');
  await LocalStorageService.instance.ensureInitialized();
  await AppThemeController.instance.ensureInitialized();

  runApp(
    ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      child: const MyApp(),
    ),
  );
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

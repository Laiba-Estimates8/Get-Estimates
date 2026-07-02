import 'package:app/app.dart';
import 'package:app/core/di/injection.dart';
import 'package:app/core/services/error_monitoring_bootstrap.dart';
import 'package:app/core/services/firebase_app_bootstrap.dart';
import 'package:app/core/services/local_storage_service.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await FirebaseAppBootstrap.initialize();
  } catch (error, stackTrace) {
    debugPrint('Firebase initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  await configureDependencies();
  await ErrorMonitoringBootstrap.initialize(appName: 'GetEstimates-Fabricator');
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

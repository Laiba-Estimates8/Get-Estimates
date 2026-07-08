import 'package:app/app.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/services/error_monitoring_bootstrap.dart';
import 'package:app/core/services/firebase_app_bootstrap.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/shared/presentation/bloc_observer/app_bloc_observer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = AppBlocObserver();
  await Hive.initFlutter();

  try {
    await FirebaseAppBootstrap.initialize();
  } catch (error, stackTrace) {
    FabricatorLogger.error(
      'firebase_initialize_failed',
      <String, Object?>{
        'feature': 'bootstrap',
        'route': 'bootstrap',
        'errorType': error.runtimeType.toString(),
      },
      error: error,
      stackTrace: stackTrace,
    );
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

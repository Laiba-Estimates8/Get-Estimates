import 'dart:async';

import 'package:app/app.dart';
import 'package:app/features/notifications/application/notification_destination.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/services/error_monitoring_bootstrap.dart';
import 'package:app/core/services/firebase_app_bootstrap.dart';
import 'package:app/features/notifications/data/services/fabricator_notification_service.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/core/sync/fabricator_operation_outbox.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_store_billing_repository.dart';
import 'package:app/features/architect_workspace/data/project_upload_repository.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/past_projects/domain/repositories/fabricator_past_projects_repository.dart';
import 'package:app/features/subscription/data/datasources/fabricator_subscription_remote_data_source.dart';
import 'package:app/shared/presentation/bloc_observer/app_bloc_observer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = AppBlocObserver();
  await Hive.initFlutter();
  await FabricatorOperationOutbox.instance.initialize();

  await FirebaseAppBootstrap.initialize();
  if (FirebaseAppBootstrap.status == FirebaseBootstrapStatus.failed) {
    FabricatorLogger.error('firebase_initialize_failed', <String, Object?>{
      'feature': 'bootstrap',
      'route': 'bootstrap',
      'errorCode': FirebaseAppBootstrap.failureCode ?? 'unknown',
    });
  }

  await configureDependencies();
  if (FirebaseAppBootstrap.status == FirebaseBootstrapStatus.ready) {
    ProjectUploadRepository.instance.onCompleted =
        ArchitectWorkspaceStore.instance.load;
    getIt<FabricatorBidProjectsRepositoryContract>();
    getIt<FabricatorPastProjectsRepository>();
    getIt<FabricatorSubscriptionRemoteDataSource>();
    try {
      getIt<FabricatorStoreBillingRepository>();
    } catch (error) {
      FabricatorLogger.warning('store_listener_unavailable', <String, Object?>{
        'errorType': error.runtimeType.toString(),
      });
    }
    unawaited(FabricatorOperationOutbox.instance.processDue());
  }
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

  if (FirebaseAppBootstrap.status == FirebaseBootstrapStatus.ready) {
    unawaited(_initializeNotifications());
  }
}

Future<void> _initializeNotifications() async {
  try {
    await FabricatorNotificationService.instance
        .initialize(
          router: (payload) {
            final destination = notificationDestination(payload);
            void openDestination() {
              if (destination == AppRouter.fabricatorInterface &&
                  '${payload['action'] ?? ''}'.startsWith('story_')) {
                PendingStoryLaunch.schedule(
                  storyId: '${payload['storyId']}',
                  ownerId: '${payload['ownerId']}',
                );
              }
              AppRouter.router.push(
                destination,
                extra: notificationArguments(payload),
              );
            }

            if (AppRouter.router.routeInformationProvider.value.uri.path ==
                AppRouter.splash) {
              // Let startup finish before opening the alert above its target.
              // Otherwise the splash/auth redirect can cover the inbox.
              void afterStartup() {
                if (AppRouter.router.routeInformationProvider.value.uri.path ==
                    AppRouter.splash) {
                  return;
                }
                AppRouter.router.routeInformationProvider.removeListener(
                  afterStartup,
                );
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  openDestination();
                });
              }

              AppRouter.router.routeInformationProvider.addListener(
                afterStartup,
              );
            } else {
              openDestination();
            }
          },
        )
        .timeout(const Duration(seconds: 8));
  } on TimeoutException {
    FabricatorLogger.warning(
      'notification_initialize_timeout',
      <String, Object?>{
        'feature': 'notifications',
        'route': 'bootstrap',
        'errorCode': 'timeout',
      },
    );
  } catch (error, stackTrace) {
    FabricatorLogger.error(
      'notification_initialize_failed',
      <String, Object?>{
        'feature': 'notifications',
        'route': 'bootstrap',
        'errorCode': error.runtimeType.toString(),
      },
      error: error,
      stackTrace: stackTrace,
    );
  }
}

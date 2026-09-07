import 'package:app/features/notifications/application/usecases/watch_notifications_usecase.dart';
import 'package:app/features/notifications/application/usecases/mark_notification_read_usecase.dart';
import 'package:app/features/notifications/data/datasources/notifications_local_datasource.dart';
import 'package:app/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:app/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

void registerNotificationDependencies(GetIt getIt) {
  if (!getIt.isRegistered<NotificationsLocalDataSource>()) {
    getIt.registerLazySingleton<NotificationsLocalDataSource>(
      NotificationsLocalDataSource.new,
    );
  }
  if (!getIt.isRegistered<NotificationsRemoteDataSource>()) {
    getIt.registerLazySingleton<NotificationsRemoteDataSource>(
      () => NotificationsRemoteDataSource(
        getIt<FirebaseAuth>(),
        getIt<FirebaseFirestore>(),
      ),
    );
  }
  if (!getIt.isRegistered<NotificationsRepository>()) {
    getIt.registerLazySingleton<NotificationsRepository>(
      () => NotificationsRepositoryImpl(
        getIt<NotificationsRemoteDataSource>(),
        getIt<NotificationsLocalDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<WatchNotificationsUseCase>()) {
    getIt.registerLazySingleton<WatchNotificationsUseCase>(
      () => WatchNotificationsUseCase(getIt<NotificationsRepository>()),
    );
  }
  if (!getIt.isRegistered<NotificationsCubit>()) {
    getIt.registerFactory<NotificationsCubit>(
      () => NotificationsCubit(
        getIt<WatchNotificationsUseCase>(),
        MarkNotificationReadUseCase(getIt<NotificationsRepository>()),
      ),
    );
  }
}

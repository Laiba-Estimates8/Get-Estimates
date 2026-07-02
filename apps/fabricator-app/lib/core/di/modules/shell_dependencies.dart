import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_saved_projects_glow_usecase.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';
import 'package:app/features/shell/application/usecases/watch_fabricator_shell_projects_usecase.dart';
import 'package:app/features/shell/application/usecases/watch_fabricator_shell_usecase.dart';
import 'package:app/features/shell/data/datasources/shell_local_datasource.dart';
import 'package:app/features/shell/data/datasources/shell_remote_datasource.dart';
import 'package:app/features/shell/data/repositories/fabricator_shell_projects_repository_impl.dart';
import 'package:app/features/shell/data/repositories/fabricator_shell_repository_impl.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_projects_repository.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_repository.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_projects_cubit.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_shell_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

void registerShellDependencies(GetIt getIt) {
  if (!getIt.isRegistered<ShellLocalDataSource>()) {
    getIt.registerLazySingleton<ShellLocalDataSource>(ShellLocalDataSource.new);
  }
  if (!getIt.isRegistered<ShellRemoteDataSource>()) {
    getIt.registerLazySingleton<ShellRemoteDataSource>(
      () => ShellRemoteDataSource(
        getIt<FirebaseAuth>(),
        getIt<FirebaseFirestore>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorShellRepository>()) {
    getIt.registerLazySingleton<FabricatorShellRepository>(
      () => FabricatorShellRepositoryImpl(
        getIt<ShellRemoteDataSource>(),
        getIt<ShellLocalDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<WatchFabricatorShellUseCase>()) {
    getIt.registerLazySingleton<WatchFabricatorShellUseCase>(
      () => WatchFabricatorShellUseCase(getIt<FabricatorShellRepository>()),
    );
  }
  if (!getIt.isRegistered<FabricatorShellProjectsRepository>()) {
    getIt.registerLazySingleton<FabricatorShellProjectsRepository>(
      () => FabricatorShellProjectsRepositoryImpl(
        getIt<FabricatorBidProjectsRepositoryContract>(),
        getIt<SavedProjectsRepository>(),
        getIt<FabricatorShellRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<WatchFabricatorShellProjectsUseCase>()) {
    getIt.registerLazySingleton<WatchFabricatorShellProjectsUseCase>(
      () => WatchFabricatorShellProjectsUseCase(
        getIt<FabricatorShellProjectsRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorShellCubit>()) {
    getIt.registerFactory<FabricatorShellCubit>(
      () => FabricatorShellCubit(getIt<WatchFabricatorShellUseCase>()),
    );
  }
  if (!getIt.isRegistered<FabricatorProjectsCubit>()) {
    getIt.registerFactory<FabricatorProjectsCubit>(
      () => FabricatorProjectsCubit(
        getIt<WatchFabricatorShellProjectsUseCase>(),
        getIt<ClearSavedProjectsGlowUseCase>(),
      ),
    );
  }
}

import 'package:app/features/past_projects/application/usecases/load_fabricator_past_project_usecase.dart';
import 'package:app/features/past_projects/application/usecases/reorder_fabricator_past_projects_usecase.dart';
import 'package:app/features/past_projects/application/usecases/save_fabricator_past_project_usecase.dart';
import 'package:app/features/past_projects/application/usecases/watch_fabricator_past_projects_usecase.dart';
import 'package:app/features/past_projects/data/repositories/firestore_fabricator_past_projects_repository.dart';
import 'package:app/features/past_projects/domain/repositories/fabricator_past_projects_repository.dart';
import 'package:app/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart';
import 'package:get_it/get_it.dart';

void registerPastProjectsDependencies(GetIt getIt) {
  if (!getIt.isRegistered<FabricatorPastProjectsRepository>()) {
    getIt.registerLazySingleton<FabricatorPastProjectsRepository>(
      FirestoreFabricatorPastProjectsRepository.new,
    );
  }
  if (!getIt.isRegistered<WatchFabricatorPastProjectsUseCase>()) {
    getIt.registerLazySingleton<WatchFabricatorPastProjectsUseCase>(
      () => WatchFabricatorPastProjectsUseCase(
        getIt<FabricatorPastProjectsRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<LoadFabricatorPastProjectUseCase>()) {
    getIt.registerLazySingleton<LoadFabricatorPastProjectUseCase>(
      () => LoadFabricatorPastProjectUseCase(
        getIt<FabricatorPastProjectsRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<SaveFabricatorPastProjectUseCase>()) {
    getIt.registerLazySingleton<SaveFabricatorPastProjectUseCase>(
      () => SaveFabricatorPastProjectUseCase(
        getIt<FabricatorPastProjectsRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<ReorderFabricatorPastProjectsUseCase>()) {
    getIt.registerLazySingleton<ReorderFabricatorPastProjectsUseCase>(
      () => ReorderFabricatorPastProjectsUseCase(
        getIt<FabricatorPastProjectsRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorPastProjectsCubit>()) {
    getIt.registerFactory<FabricatorPastProjectsCubit>(
      () => FabricatorPastProjectsCubit(
        getIt<WatchFabricatorPastProjectsUseCase>(),
        getIt<LoadFabricatorPastProjectUseCase>(),
        getIt<SaveFabricatorPastProjectUseCase>(),
        getIt<ReorderFabricatorPastProjectsUseCase>(),
      ),
    );
  }
}

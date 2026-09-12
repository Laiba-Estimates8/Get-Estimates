import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_estimate_draft_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_saved_estimates_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_saved_projects_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/delete_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/load_estimate_draft_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/publish_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_estimate_draft_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_estimate_with_side_effects_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/watch_saved_estimates_state_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/watch_saved_projects_state_usecase.dart';
import 'package:app/features/estimates/shared/data/datasources/estimate_publish_remote_datasource.dart';
import 'package:app/features/estimates/shared/data/datasources/estimate_draft_local_datasource.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_projects_local_datasource.dart';
import 'package:app/features/estimates/shared/data/repositories/estimate_publish_repository_impl.dart';
import 'package:app/features/estimates/shared/data/repositories/estimate_draft_repository_impl.dart';
import 'package:app/features/estimates/shared/data/repositories/saved_estimates_repository_impl.dart';
import 'package:app/features/estimates/shared/data/repositories/saved_projects_repository_impl.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_publish_repository.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_draft_repository.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_estimates_cubit.dart';
import 'package:app/features/estimates/shared/presentation/cubit/estimate_action_cubit.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_projects_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_export_repository.dart';
import 'package:app/features/estimates/shared/data/repositories/pdf_estimate_export_repository.dart';
import 'package:app/features/estimates/shared/application/usecases/share_estimate_usecase.dart';
import 'package:app/features/estimates/shared/domain/repositories/product_pricing_repository.dart';
import 'package:app/features/estimates/shared/data/repositories/firestore_product_pricing_repository.dart';
import 'package:app/features/estimates/shared/presentation/cubit/product_pricing_cubit.dart';
import 'package:app/features/estimates/windows/domain/window_pricing_repository.dart';
import 'package:app/features/estimates/windows/data/firestore_window_pricing_repository.dart';
import 'package:app/features/estimates/windows/presentation/cubit/window_pricing_cubit.dart';

void registerEstimateDependencies(GetIt getIt) {
  if (!getIt.isRegistered<EstimateExportRepository>()) {
    getIt.registerLazySingleton<EstimateExportRepository>(
      PdfEstimateExportRepository.new,
    );
    getIt.registerFactory(
      () => ShareEstimateUseCase(getIt<EstimateExportRepository>()),
    );
  }
  if (!getIt.isRegistered<ProductPricingRepository>()) {
    getIt.registerLazySingleton<ProductPricingRepository>(
      () => FirestoreProductPricingRepository(FirebaseFirestore.instance),
    );
    getIt.registerFactory(
      () => ProductPricingCubit(
        WatchProductPriceUseCase(getIt<ProductPricingRepository>()),
      ),
    );
  }
  if (!getIt.isRegistered<WindowPricingRepository>()) {
    getIt.registerLazySingleton<WindowPricingRepository>(
      () => FirestoreWindowPricingRepository(FirebaseFirestore.instance),
    );
    getIt.registerFactory(
      () => WindowPricingCubit(
        WatchWindowPricingUseCase(getIt<WindowPricingRepository>()),
      ),
    );
  }
  if (!getIt.isRegistered<EstimateDraftLocalDataSource>()) {
    getIt.registerLazySingleton<EstimateDraftLocalDataSource>(
      EstimateDraftLocalDataSource.new,
    );
  }

  if (!getIt.isRegistered<SavedEstimatesLocalDataSource>()) {
    getIt.registerLazySingleton<SavedEstimatesLocalDataSource>(
      () => SavedEstimatesLocalDataSource(
        currentUserId: () => FirebaseAuth.instance.currentUser?.uid,
        authChanges: FirebaseAuth.instance.authStateChanges().map(
          (user) => user?.uid,
        ),
      ),
      dispose: (instance) => instance.dispose(),
    );
  }

  if (!getIt.isRegistered<SavedProjectsLocalDataSource>()) {
    getIt.registerLazySingleton<SavedProjectsLocalDataSource>(
      () => SavedProjectsLocalDataSource(
        currentUserId: () => FirebaseAuth.instance.currentUser?.uid,
        authChanges: FirebaseAuth.instance.authStateChanges().map(
          (user) => user?.uid,
        ),
      ),
      dispose: (instance) => instance.dispose(),
    );
  }

  if (!getIt.isRegistered<EstimatePublishRemoteDataSource>()) {
    getIt.registerLazySingleton<EstimatePublishRemoteDataSource>(
      () => EstimatePublishRemoteDataSource(
        FirebaseAuth.instance,
        FirebaseFirestore.instance,
      ),
    );
  }

  if (!getIt.isRegistered<EstimateDraftRepository>()) {
    getIt.registerLazySingleton<EstimateDraftRepository>(
      () => EstimateDraftRepositoryImpl(getIt<EstimateDraftLocalDataSource>()),
    );
  }

  if (!getIt.isRegistered<SavedEstimatesRepository>()) {
    getIt.registerLazySingleton<SavedEstimatesRepository>(
      () => SavedEstimatesRepositoryImpl(
        getIt<SavedEstimatesLocalDataSource>(),
        getIt<EstimateDraftLocalDataSource>(),
      ),
    );
  }

  if (!getIt.isRegistered<SavedProjectsRepository>()) {
    getIt.registerLazySingleton<SavedProjectsRepository>(
      () => SavedProjectsRepositoryImpl(getIt<SavedProjectsLocalDataSource>()),
    );
  }

  if (!getIt.isRegistered<EstimatePublishRepository>()) {
    getIt.registerLazySingleton<EstimatePublishRepository>(
      () => EstimatePublishRepositoryImpl(
        getIt<EstimatePublishRemoteDataSource>(),
      ),
    );
  }

  if (!getIt.isRegistered<LoadEstimateDraftUseCase>()) {
    getIt.registerLazySingleton<LoadEstimateDraftUseCase>(
      () => LoadEstimateDraftUseCase(getIt<EstimateDraftRepository>()),
    );
  }

  if (!getIt.isRegistered<SaveEstimateDraftUseCase>()) {
    getIt.registerLazySingleton<SaveEstimateDraftUseCase>(
      () => SaveEstimateDraftUseCase(getIt<EstimateDraftRepository>()),
    );
  }

  if (!getIt.isRegistered<ClearEstimateDraftUseCase>()) {
    getIt.registerLazySingleton<ClearEstimateDraftUseCase>(
      () => ClearEstimateDraftUseCase(getIt<EstimateDraftRepository>()),
    );
  }

  if (!getIt.isRegistered<WatchSavedEstimatesStateUseCase>()) {
    getIt.registerLazySingleton<WatchSavedEstimatesStateUseCase>(
      () => WatchSavedEstimatesStateUseCase(getIt<SavedEstimatesRepository>()),
    );
  }

  if (!getIt.isRegistered<SaveSavedEstimateUseCase>()) {
    getIt.registerLazySingleton<SaveSavedEstimateUseCase>(
      () => SaveSavedEstimateUseCase(getIt<SavedEstimatesRepository>()),
    );
  }

  if (!getIt.isRegistered<DeleteSavedEstimateUseCase>()) {
    getIt.registerLazySingleton<DeleteSavedEstimateUseCase>(
      () => DeleteSavedEstimateUseCase(getIt<SavedEstimatesRepository>()),
    );
  }

  if (!getIt.isRegistered<ClearSavedEstimatesGlowUseCase>()) {
    getIt.registerLazySingleton<ClearSavedEstimatesGlowUseCase>(
      () => ClearSavedEstimatesGlowUseCase(getIt<SavedEstimatesRepository>()),
    );
  }

  if (!getIt.isRegistered<WatchSavedProjectsStateUseCase>()) {
    getIt.registerLazySingleton<WatchSavedProjectsStateUseCase>(
      () => WatchSavedProjectsStateUseCase(getIt<SavedProjectsRepository>()),
    );
  }

  if (!getIt.isRegistered<SaveSavedProjectUseCase>()) {
    getIt.registerLazySingleton<SaveSavedProjectUseCase>(
      () => SaveSavedProjectUseCase(getIt<SavedProjectsRepository>()),
    );
  }

  if (!getIt.isRegistered<SaveEstimateWithSideEffectsUseCase>()) {
    getIt.registerLazySingleton<SaveEstimateWithSideEffectsUseCase>(
      () => SaveEstimateWithSideEffectsUseCase(
        getIt<SaveSavedEstimateUseCase>(),
        getIt<EstimatePublishRepository>(),
        currentUserId: () => FirebaseAuth.instance.currentUser?.uid,
      ),
    );
  }

  if (!getIt.isRegistered<PublishSavedProjectUseCase>()) {
    getIt.registerLazySingleton<PublishSavedProjectUseCase>(
      () => PublishSavedProjectUseCase(
        getIt<SaveSavedProjectUseCase>(),
        getIt<EstimatePublishRepository>(),
      ),
    );
  }

  if (!getIt.isRegistered<ClearSavedProjectsGlowUseCase>()) {
    getIt.registerLazySingleton<ClearSavedProjectsGlowUseCase>(
      () => ClearSavedProjectsGlowUseCase(getIt<SavedProjectsRepository>()),
    );
  }

  if (!getIt.isRegistered<SavedEstimatesCubit>()) {
    getIt.registerLazySingleton<SavedEstimatesCubit>(
      () => SavedEstimatesCubit(
        getIt<WatchSavedEstimatesStateUseCase>(),
        getIt<SaveSavedEstimateUseCase>(),
        getIt<DeleteSavedEstimateUseCase>(),
        getIt<ClearSavedEstimatesGlowUseCase>(),
      ),
      dispose: (instance) => instance.close(),
    );
  }

  if (!getIt.isRegistered<EstimateActionCubit>()) {
    getIt.registerLazySingleton<EstimateActionCubit>(
      () => EstimateActionCubit(
        getIt<SaveEstimateWithSideEffectsUseCase>(),
        getIt<PublishSavedProjectUseCase>(),
        getIt<DeleteSavedEstimateUseCase>(),
      ),
      dispose: (instance) => instance.close(),
    );
  }

  if (!getIt.isRegistered<SavedProjectsCubit>()) {
    getIt.registerLazySingleton<SavedProjectsCubit>(
      () => SavedProjectsCubit(
        getIt<WatchSavedProjectsStateUseCase>(),
        getIt<SaveSavedProjectUseCase>(),
        getIt<ClearSavedProjectsGlowUseCase>(),
      ),
      dispose: (instance) => instance.close(),
    );
  }
}

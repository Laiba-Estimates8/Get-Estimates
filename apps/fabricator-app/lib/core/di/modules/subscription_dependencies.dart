import 'package:app/features/subscription/data/datasources/fabricator_subscription_local_data_source.dart';
import 'package:app/features/subscription/data/datasources/fabricator_subscription_remote_data_source.dart';
import 'package:app/features/subscription/data/repositories/fabricator_subscription_repository_impl.dart';
import 'package:app/features/subscription/data/repositories/fabricator_store_billing_repository_impl.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_subscription_repository.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_store_billing_repository.dart';
import 'package:app/features/subscription/domain/usecases/ensure_fabricator_subscription_record_usecase.dart';
import 'package:app/features/subscription/domain/usecases/submit_fabricator_subscription_payment_proof_usecase.dart';
import 'package:app/features/subscription/domain/usecases/update_fabricator_subscription_cancel_preference_usecase.dart';
import 'package:app/features/subscription/domain/usecases/watch_fabricator_subscription_view_data_usecase.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_subscription_cubit.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_store_billing_cubit.dart';
import 'package:app/features/subscription/data/repositories/architect_subscription_repository_impl.dart';
import 'package:app/features/subscription/domain/repositories/architect_subscription_repository.dart';
import 'package:app/features/subscription/presentation/cubit/architect_subscription_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

void registerSubscriptionDependencies(GetIt getIt) {
  if (!getIt.isRegistered<ArchitectSubscriptionRepository>()) {
    getIt.registerLazySingleton<ArchitectSubscriptionRepository>(
      () => ArchitectSubscriptionRepositoryImpl(
        getIt<FirebaseAuth>(),
        getIt<FirebaseFirestore>(),
      ),
    );
  }
  if (!getIt.isRegistered<ArchitectSubscriptionCubit>()) {
    getIt.registerFactory<ArchitectSubscriptionCubit>(
      () =>
          ArchitectSubscriptionCubit(getIt<ArchitectSubscriptionRepository>()),
    );
  }
  if (!getIt.isRegistered<FabricatorSubscriptionLocalDataSource>()) {
    getIt.registerLazySingleton<FabricatorSubscriptionLocalDataSource>(
      FabricatorSubscriptionLocalDataSource.new,
    );
  }
  if (!getIt.isRegistered<FabricatorSubscriptionRemoteDataSource>()) {
    getIt.registerLazySingleton<FabricatorSubscriptionRemoteDataSource>(
      () => FabricatorSubscriptionRemoteDataSource(
        getIt<FirebaseAuth>(),
        getIt<FirebaseFirestore>(),
        getIt<FirebaseStorage>(),
        FirebaseFunctions.instance,
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorSubscriptionRepository>()) {
    getIt.registerLazySingleton<FabricatorSubscriptionRepository>(
      () => FabricatorSubscriptionRepositoryImpl(
        getIt<FabricatorSubscriptionRemoteDataSource>(),
        getIt<FabricatorSubscriptionLocalDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<WatchFabricatorSubscriptionViewDataUseCase>()) {
    getIt.registerLazySingleton<WatchFabricatorSubscriptionViewDataUseCase>(
      () => WatchFabricatorSubscriptionViewDataUseCase(
        getIt<FabricatorSubscriptionRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<EnsureFabricatorSubscriptionRecordUseCase>()) {
    getIt.registerLazySingleton<EnsureFabricatorSubscriptionRecordUseCase>(
      () => EnsureFabricatorSubscriptionRecordUseCase(
        getIt<FabricatorSubscriptionRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<SubmitFabricatorSubscriptionPaymentProofUseCase>()) {
    getIt
        .registerLazySingleton<SubmitFabricatorSubscriptionPaymentProofUseCase>(
          () => SubmitFabricatorSubscriptionPaymentProofUseCase(
            getIt<FabricatorSubscriptionRepository>(),
          ),
        );
  }
  if (!getIt
      .isRegistered<UpdateFabricatorSubscriptionCancelPreferenceUseCase>()) {
    getIt.registerLazySingleton<
      UpdateFabricatorSubscriptionCancelPreferenceUseCase
    >(
      () => UpdateFabricatorSubscriptionCancelPreferenceUseCase(
        getIt<FabricatorSubscriptionRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorSubscriptionCubit>()) {
    getIt.registerFactory<FabricatorSubscriptionCubit>(
      () => FabricatorSubscriptionCubit(
        getIt<WatchFabricatorSubscriptionViewDataUseCase>(),
        getIt<EnsureFabricatorSubscriptionRecordUseCase>(),
        getIt<SubmitFabricatorSubscriptionPaymentProofUseCase>(),
        getIt<UpdateFabricatorSubscriptionCancelPreferenceUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorStoreBillingRepository>()) {
    getIt.registerLazySingleton<FabricatorStoreBillingRepository>(
      () => FabricatorStoreBillingRepositoryImpl(
        InAppPurchase.instance,
        FirebaseFunctions.instance,
        getIt<FirebaseAuth>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorStoreBillingCubit>()) {
    getIt.registerFactory<FabricatorStoreBillingCubit>(
      () => FabricatorStoreBillingCubit(
        getIt<FabricatorStoreBillingRepository>(),
      ),
    );
  }
}

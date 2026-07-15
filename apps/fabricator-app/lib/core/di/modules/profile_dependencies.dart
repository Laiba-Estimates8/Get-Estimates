import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/profile/application/usecases/load_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/load_public_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/remove_profile_photo_usecase.dart';
import 'package:app/features/profile/application/usecases/request_account_deletion_usecase.dart';
import 'package:app/features/profile/application/usecases/sign_out_usecase.dart';
import 'package:app/features/profile/application/usecases/submit_fabricator_public_review_usecase.dart';
import 'package:app/features/profile/application/usecases/update_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/update_profile_photo_usecase.dart';
import 'package:app/features/profile/application/usecases/watch_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/watch_fabricator_review_bundle_usecase.dart';
import 'package:app/features/profile/data/datasources/profile_local_datasource.dart';
import 'package:app/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:app/features/profile/data/datasources/profile_reviews_remote_datasource.dart';
import 'package:app/features/profile/data/repositories/fabricator_profile_reviews_repository_impl.dart';
import 'package:app/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:app/features/profile/domain/repositories/fabricator_profile_reviews_repository.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';
import 'package:app/features/profile/presentation/cubit/edit_profile_cubit.dart';
import 'package:app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

void registerProfileDependencies(GetIt getIt) {
  if (!getIt.isRegistered<ProfileLocalDataSource>()) {
    getIt.registerLazySingleton<ProfileLocalDataSource>(
      ProfileLocalDataSource.new,
    );
  }
  if (!getIt.isRegistered<ProfileRemoteDataSource>()) {
    getIt.registerLazySingleton<ProfileRemoteDataSource>(
      () => ProfileRemoteDataSource(
        getIt<FirebaseAuth>(),
        getIt<FirebaseFirestore>(),
      ),
    );
  }
  if (!getIt.isRegistered<ProfileRepository>()) {
    getIt.registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(
        getIt<ProfileRemoteDataSource>(),
        getIt<ProfileLocalDataSource>(),
        getIt<LocalStorageService>(),
      ),
    );
  }
  if (!getIt.isRegistered<ProfileReviewsRemoteDataSource>()) {
    getIt.registerLazySingleton<ProfileReviewsRemoteDataSource>(
      () => ProfileReviewsRemoteDataSource(getIt<FirebaseFirestore>()),
    );
  }
  if (!getIt.isRegistered<FabricatorProfileReviewsRepository>()) {
    getIt.registerLazySingleton<FabricatorProfileReviewsRepository>(
      () => FabricatorProfileReviewsRepositoryImpl(
        getIt<ProfileReviewsRemoteDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<LoadProfileUseCase>()) {
    getIt.registerLazySingleton<LoadProfileUseCase>(
      () => LoadProfileUseCase(getIt<ProfileRepository>()),
    );
  }
  if (!getIt.isRegistered<LoadPublicProfileUseCase>()) {
    getIt.registerLazySingleton<LoadPublicProfileUseCase>(
      () => LoadPublicProfileUseCase(getIt<ProfileRepository>()),
    );
  }
  if (!getIt.isRegistered<WatchProfileUseCase>()) {
    getIt.registerLazySingleton<WatchProfileUseCase>(
      () => WatchProfileUseCase(getIt<ProfileRepository>()),
    );
  }
  if (!getIt.isRegistered<WatchFabricatorReviewBundleUseCase>()) {
    getIt.registerLazySingleton<WatchFabricatorReviewBundleUseCase>(
      () => WatchFabricatorReviewBundleUseCase(
        getIt<FabricatorProfileReviewsRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<SubmitFabricatorPublicReviewUseCase>()) {
    getIt.registerLazySingleton<SubmitFabricatorPublicReviewUseCase>(
      () => SubmitFabricatorPublicReviewUseCase(
        getIt<FabricatorProfileReviewsRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<UpdateProfileUseCase>()) {
    getIt.registerLazySingleton<UpdateProfileUseCase>(
      () => UpdateProfileUseCase(getIt<ProfileRepository>()),
    );
  }
  if (!getIt.isRegistered<UpdateProfilePhotoUseCase>()) {
    getIt.registerLazySingleton<UpdateProfilePhotoUseCase>(
      () => UpdateProfilePhotoUseCase(getIt<ProfileRepository>()),
    );
  }
  if (!getIt.isRegistered<RemoveProfilePhotoUseCase>()) {
    getIt.registerLazySingleton<RemoveProfilePhotoUseCase>(
      () => RemoveProfilePhotoUseCase(getIt<ProfileRepository>()),
    );
  }
  if (!getIt.isRegistered<SignOutUseCase>()) {
    getIt.registerLazySingleton<SignOutUseCase>(
      () => SignOutUseCase(getIt<ProfileRepository>()),
    );
  }
  if (!getIt.isRegistered<RequestAccountDeletionUseCase>()) {
    getIt.registerLazySingleton<RequestAccountDeletionUseCase>(
      () => RequestAccountDeletionUseCase(getIt<ProfileRepository>()),
    );
  }
  if (!getIt.isRegistered<ProfileCubit>()) {
    getIt.registerFactory<ProfileCubit>(
      () => ProfileCubit(
        getIt<WatchProfileUseCase>(),
        getIt<SignOutUseCase>(),
        getIt<RequestAccountDeletionUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<EditProfileCubit>()) {
    getIt.registerFactory<EditProfileCubit>(
      () => EditProfileCubit(
        getIt<LoadProfileUseCase>(),
        getIt<UpdateProfileUseCase>(),
        getIt<UpdateProfilePhotoUseCase>(),
        getIt<RemoveProfilePhotoUseCase>(),
      ),
    );
  }
}

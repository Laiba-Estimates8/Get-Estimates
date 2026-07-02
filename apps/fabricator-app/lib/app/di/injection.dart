import 'package:app/core/fabricator/fabricator_user_state_repository.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/data/repositories/authentication_repository.dart';
import 'package:app/features/authentication/data/repositories/fabricator_verification_repository_impl.dart';
import 'package:app/features/authentication/domain/usecases/complete_phone_verification_usecase.dart';
import 'package:app/features/authentication/domain/usecases/create_phone_credential_usecase.dart';
import 'package:app/features/authentication/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/authentication/domain/usecases/resolve_startup_target_usecase.dart';
import 'package:app/features/authentication/domain/usecases/sign_in_with_phone_password_usecase.dart';
import 'package:app/features/authentication/domain/usecases/submit_fabricator_verification_usecase.dart';
import 'package:app/features/authentication/domain/usecases/verify_phone_number_usecase.dart';
import 'package:app/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart';
import 'package:app/features/bid_projects/domain/usecases/load_bid_project_context_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/submit_bid_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_open_bid_listings_usecase.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_bid_feed_cubit.dart';
import 'package:app/features/bid_projects/presentation/cubit/fabricator_submit_bid_cubit.dart';
import 'package:get_it/get_it.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  if (getIt.isRegistered<AuthenticationRepository>()) {
    return;
  }

  getIt.registerLazySingleton<LocalStorageService>(() => LocalStorageService.instance);
  getIt.registerLazySingleton<AuthenticationRepository>(
    () => AuthenticationRepository.instance,
  );
  getIt.registerLazySingleton<FabricatorUserStateRepository>(
    () => FabricatorUserStateRepository.instance,
  );
  getIt.registerLazySingleton<FabricatorVerificationRepositoryImpl>(
    FabricatorVerificationRepositoryImpl.new,
  );

  getIt.registerLazySingleton<ResolveStartupTargetUseCase>(
    () => ResolveStartupTargetUseCase(
      localStorageService: getIt<LocalStorageService>(),
      authenticationRepository: getIt<AuthenticationRepository>(),
      fabricatorUserStateRepository: getIt<FabricatorUserStateRepository>(),
    ),
  );
  getIt.registerLazySingleton<ResolvePostAuthRouteUseCase>(
    () => ResolvePostAuthRouteUseCase(getIt<FabricatorUserStateRepository>()),
  );
  getIt.registerLazySingleton<SignInWithPhonePasswordUseCase>(
    () => SignInWithPhonePasswordUseCase(getIt<AuthenticationRepository>()),
  );
  getIt.registerLazySingleton<VerifyPhoneNumberUseCase>(
    () => VerifyPhoneNumberUseCase(getIt<AuthenticationRepository>()),
  );
  getIt.registerLazySingleton<CreatePhoneCredentialUseCase>(
    () => CreatePhoneCredentialUseCase(getIt<AuthenticationRepository>()),
  );
  getIt.registerLazySingleton<CompletePhoneVerificationUseCase>(
    () => CompletePhoneVerificationUseCase(getIt<AuthenticationRepository>()),
  );
  getIt.registerLazySingleton<SubmitFabricatorVerificationUseCase>(
    () => SubmitFabricatorVerificationUseCase(
      getIt<FabricatorVerificationRepositoryImpl>(),
    ),
  );

  getIt.registerLazySingleton<FirestoreFabricatorBidProjectsRepository>(
    () => FirestoreFabricatorBidProjectsRepository.instance,
  );
  getIt.registerLazySingleton<WatchOpenBidListingsUseCase>(
    () => WatchOpenBidListingsUseCase(
      getIt<FirestoreFabricatorBidProjectsRepository>(),
    ),
  );
  getIt.registerLazySingleton<LoadBidProjectContextUseCase>(
    () => LoadBidProjectContextUseCase(
      getIt<FirestoreFabricatorBidProjectsRepository>(),
    ),
  );
  getIt.registerLazySingleton<SubmitBidUseCase>(
    () => SubmitBidUseCase(getIt<FirestoreFabricatorBidProjectsRepository>()),
  );
  getIt.registerFactory<FabricatorBidFeedCubit>(
    () => FabricatorBidFeedCubit(getIt<WatchOpenBidListingsUseCase>()),
  );
  getIt.registerFactory<FabricatorSubmitBidCubit>(
    () => FabricatorSubmitBidCubit(
      getIt<LoadBidProjectContextUseCase>(),
      getIt<SubmitBidUseCase>(),
    ),
  );
}

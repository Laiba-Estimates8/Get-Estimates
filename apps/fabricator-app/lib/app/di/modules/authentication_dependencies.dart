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
import 'package:get_it/get_it.dart';

void registerAuthenticationDependencies(GetIt getIt) {
  if (!getIt.isRegistered<AuthenticationRepository>()) {
    getIt.registerLazySingleton<AuthenticationRepository>(
      () => AuthenticationRepository.instance,
    );
  }
  if (!getIt.isRegistered<FabricatorUserStateRepository>()) {
    getIt.registerLazySingleton<FabricatorUserStateRepository>(
      () => FabricatorUserStateRepository.instance,
    );
  }
  if (!getIt.isRegistered<FabricatorVerificationRepositoryImpl>()) {
    getIt.registerLazySingleton<FabricatorVerificationRepositoryImpl>(
      FabricatorVerificationRepositoryImpl.new,
    );
  }
  if (!getIt.isRegistered<ResolveStartupTargetUseCase>()) {
    getIt.registerLazySingleton<ResolveStartupTargetUseCase>(
      () => ResolveStartupTargetUseCase(
        localStorageService: getIt<LocalStorageService>(),
        authenticationRepository: getIt<AuthenticationRepository>(),
        fabricatorUserStateRepository: getIt<FabricatorUserStateRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<ResolvePostAuthRouteUseCase>()) {
    getIt.registerLazySingleton<ResolvePostAuthRouteUseCase>(
      () => ResolvePostAuthRouteUseCase(getIt<FabricatorUserStateRepository>()),
    );
  }
  if (!getIt.isRegistered<SignInWithPhonePasswordUseCase>()) {
    getIt.registerLazySingleton<SignInWithPhonePasswordUseCase>(
      () => SignInWithPhonePasswordUseCase(getIt<AuthenticationRepository>()),
    );
  }
  if (!getIt.isRegistered<VerifyPhoneNumberUseCase>()) {
    getIt.registerLazySingleton<VerifyPhoneNumberUseCase>(
      () => VerifyPhoneNumberUseCase(getIt<AuthenticationRepository>()),
    );
  }
  if (!getIt.isRegistered<CreatePhoneCredentialUseCase>()) {
    getIt.registerLazySingleton<CreatePhoneCredentialUseCase>(
      () => CreatePhoneCredentialUseCase(getIt<AuthenticationRepository>()),
    );
  }
  if (!getIt.isRegistered<CompletePhoneVerificationUseCase>()) {
    getIt.registerLazySingleton<CompletePhoneVerificationUseCase>(
      () => CompletePhoneVerificationUseCase(getIt<AuthenticationRepository>()),
    );
  }
  if (!getIt.isRegistered<SubmitFabricatorVerificationUseCase>()) {
    getIt.registerLazySingleton<SubmitFabricatorVerificationUseCase>(
      () => SubmitFabricatorVerificationUseCase(
        getIt<FabricatorVerificationRepositoryImpl>(),
      ),
    );
  }
}

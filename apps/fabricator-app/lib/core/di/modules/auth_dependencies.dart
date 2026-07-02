import 'package:app/core/fabricator/fabricator_user_state_repository.dart';
import 'package:app/core/services/local_storage_service.dart';
import 'package:app/features/auth/data/datasources/auth_flow_local_datasource.dart';
import 'package:app/features/auth/data/repositories/authentication_repository.dart';
import 'package:app/features/auth/data/repositories/auth_flow_repository_impl.dart';
import 'package:app/features/auth/data/repositories/fabricator_verification_repository_impl.dart';
import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/complete_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/create_phone_credential_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_startup_target_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';
import 'package:app/features/auth/domain/usecases/sign_in_with_phone_password_usecase.dart';
import 'package:app/features/auth/domain/usecases/submit_fabricator_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/update_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/verify_phone_number_usecase.dart';
import 'package:get_it/get_it.dart';

void registerAuthDependencies(GetIt getIt) {
  if (!getIt.isRegistered<AuthFlowLocalDataSource>()) {
    getIt.registerLazySingleton<AuthFlowLocalDataSource>(
      () => AuthFlowLocalDataSource(getIt<LocalStorageService>()),
    );
  }
  if (!getIt.isRegistered<AuthFlowRepository>()) {
    getIt.registerLazySingleton<AuthFlowRepository>(
      () => AuthFlowRepositoryImpl(getIt<AuthFlowLocalDataSource>()),
    );
  }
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
  if (!getIt.isRegistered<LoadAuthSignUpDraftUseCase>()) {
    getIt.registerLazySingleton<LoadAuthSignUpDraftUseCase>(
      () => LoadAuthSignUpDraftUseCase(getIt<AuthFlowRepository>()),
    );
  }
  if (!getIt.isRegistered<SaveAuthSignUpDraftUseCase>()) {
    getIt.registerLazySingleton<SaveAuthSignUpDraftUseCase>(
      () => SaveAuthSignUpDraftUseCase(getIt<AuthFlowRepository>()),
    );
  }
  if (!getIt.isRegistered<LoadPendingPhoneVerificationUseCase>()) {
    getIt.registerLazySingleton<LoadPendingPhoneVerificationUseCase>(
      () => LoadPendingPhoneVerificationUseCase(getIt<AuthFlowRepository>()),
    );
  }
  if (!getIt.isRegistered<SavePendingPhoneVerificationUseCase>()) {
    getIt.registerLazySingleton<SavePendingPhoneVerificationUseCase>(
      () => SavePendingPhoneVerificationUseCase(getIt<AuthFlowRepository>()),
    );
  }
  if (!getIt.isRegistered<UpdatePendingPhoneVerificationUseCase>()) {
    getIt.registerLazySingleton<UpdatePendingPhoneVerificationUseCase>(
      () => UpdatePendingPhoneVerificationUseCase(getIt<AuthFlowRepository>()),
    );
  }
  if (!getIt.isRegistered<ClearPendingPhoneVerificationUseCase>()) {
    getIt.registerLazySingleton<ClearPendingPhoneVerificationUseCase>(
      () => ClearPendingPhoneVerificationUseCase(getIt<AuthFlowRepository>()),
    );
  }
  if (!getIt.isRegistered<SetAuthLoggedInUseCase>()) {
    getIt.registerLazySingleton<SetAuthLoggedInUseCase>(
      () => SetAuthLoggedInUseCase(getIt<AuthFlowRepository>()),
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

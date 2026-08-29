import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/usecases/resend_phone_otp_usecase.dart';
import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/application/usecases/resolve_otp_verification_route_context_usecase.dart';
import 'package:app/features/auth/application/usecases/resolve_phone_entry_route_context_usecase.dart';
import 'package:app/features/auth/application/usecases/restore_pending_phone_auth_usecase.dart';
import 'package:app/features/auth/application/usecases/start_phone_verification_usecase.dart';
import 'package:app/features/auth/application/usecases/submit_otp_verification_usecase.dart';
import 'package:app/features/auth/application/usecases/submit_sign_in_usecase.dart';
import 'package:app/features/auth/application/usecases/validate_verification_license_usecase.dart';
import 'package:app/features/auth/application/usecases/complete_guest_fabricator_profile_usecase.dart';
import 'package:app/features/auth/data/datasources/auth_flow_local_datasource.dart';
import 'package:app/features/auth/data/datasources/fabricator_guest_profile_remote_datasource.dart';
import 'package:app/features/auth/data/datasources/fabricator_verification_draft_local_datasource.dart';
import 'package:app/features/auth/data/datasources/designer_access_local_datasource.dart';
import 'package:app/features/auth/data/datasources/designer_access_remote_datasource.dart';
import 'package:app/features/auth/data/datasources/professional_access_local_datasource.dart';
import 'package:app/features/auth/data/datasources/professional_access_remote_datasource.dart';
import 'package:app/features/auth/data/repositories/authentication_repository.dart';
import 'package:app/features/auth/data/repositories/auth_flow_repository_impl.dart';
import 'package:app/features/auth/data/repositories/fabricator_guest_profile_repository_impl.dart';
import 'package:app/features/auth/data/repositories/fabricator_verification_draft_repository_impl.dart';
import 'package:app/features/auth/data/repositories/fabricator_verification_repository_impl.dart';
import 'package:app/features/auth/data/repositories/firestore_auth_route_repository.dart';
import 'package:app/features/auth/data/repositories/designer_access_repository_impl.dart';
import 'package:app/features/auth/data/repositories/professional_access_repository_impl.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';
import 'package:app/features/auth/domain/repositories/fabricator_guest_profile_repository.dart';
import 'package:app/features/auth/domain/repositories/fabricator_verification_draft_repository.dart';
import 'package:app/features/auth/domain/repositories/fabricator_verification_repository.dart';
import 'package:app/features/auth/domain/repositories/designer_access_repository.dart';
import 'package:app/features/auth/domain/repositories/professional_access_repository.dart';
import 'package:app/features/auth/domain/usecases/complete_professional_identity_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_professional_access_usecase.dart';
import 'package:app/features/auth/domain/usecases/complete_designer_identity_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_designer_access_usecase.dart';
import 'package:app/features/auth/domain/usecases/clear_fabricator_verification_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_fabricator_verification_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/request_hybrid_otp_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/auth/domain/usecases/reset_non_fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_startup_target_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_fabricator_verification_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';
import 'package:app/features/auth/domain/usecases/sign_in_with_custom_token_usecase.dart';
import 'package:app/features/auth/domain/usecases/sign_in_with_phone_password_usecase.dart';
import 'package:app/features/auth/domain/usecases/submit_fabricator_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/update_pending_phone_verification_hybrid_state_usecase.dart';
import 'package:app/features/auth/domain/usecases/update_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/verify_hybrid_otp_usecase.dart';
import 'package:app/features/auth/presentation/cubit/auth_sign_in_cubit.dart';
import 'package:app/features/auth/presentation/cubit/fabricator_verification_cubit.dart';
import 'package:app/features/auth/presentation/cubit/otp_verification_cubit.dart';
import 'package:app/features/auth/presentation/cubit/phone_entry_cubit.dart';
import 'package:app/features/auth/presentation/cubit/splash_cubit.dart';
import 'package:app/features/auth/presentation/cubit/designer_access_cubit.dart';
import 'package:app/features/auth/presentation/cubit/professional_access_cubit.dart';
import 'package:get_it/get_it.dart';

void registerAuthDependencies(GetIt getIt) {
  if (!getIt.isRegistered<ProfessionalAccessLocalDataSource>()) {
    getIt.registerLazySingleton<ProfessionalAccessLocalDataSource>(
      ProfessionalAccessLocalDataSource.new,
    );
  }
  if (!getIt.isRegistered<ProfessionalAccessRemoteDataSource>()) {
    getIt.registerLazySingleton<ProfessionalAccessRemoteDataSource>(
      ProfessionalAccessRemoteDataSource.new,
    );
  }
  if (!getIt.isRegistered<ProfessionalAccessRepository>()) {
    getIt.registerLazySingleton<ProfessionalAccessRepository>(
      () => ProfessionalAccessRepositoryImpl(
        getIt<ProfessionalAccessRemoteDataSource>(),
        getIt<ProfessionalAccessLocalDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<ResolveProfessionalAccessUseCase>()) {
    getIt.registerLazySingleton<ResolveProfessionalAccessUseCase>(
      () => ResolveProfessionalAccessUseCase(
        getIt<ProfessionalAccessRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<CompleteProfessionalIdentityUseCase>()) {
    getIt.registerLazySingleton<CompleteProfessionalIdentityUseCase>(
      () => CompleteProfessionalIdentityUseCase(
        getIt<ProfessionalAccessRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<DesignerAccessLocalDataSource>()) {
    getIt.registerLazySingleton<DesignerAccessLocalDataSource>(
      DesignerAccessLocalDataSource.new,
    );
  }
  if (!getIt.isRegistered<DesignerAccessRemoteDataSource>()) {
    getIt.registerLazySingleton<DesignerAccessRemoteDataSource>(
      DesignerAccessRemoteDataSource.new,
    );
  }
  if (!getIt.isRegistered<DesignerAccessRepository>()) {
    getIt.registerLazySingleton<DesignerAccessRepository>(
      () => DesignerAccessRepositoryImpl(
        getIt<DesignerAccessRemoteDataSource>(),
        getIt<DesignerAccessLocalDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<ResolveDesignerAccessUseCase>()) {
    getIt.registerLazySingleton<ResolveDesignerAccessUseCase>(
      () => ResolveDesignerAccessUseCase(getIt<DesignerAccessRepository>()),
    );
  }
  if (!getIt.isRegistered<CompleteDesignerIdentityUseCase>()) {
    getIt.registerLazySingleton<CompleteDesignerIdentityUseCase>(
      () => CompleteDesignerIdentityUseCase(getIt<DesignerAccessRepository>()),
    );
  }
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
  if (!getIt.isRegistered<FabricatorVerificationDraftLocalDataSource>()) {
    getIt.registerLazySingleton<FabricatorVerificationDraftLocalDataSource>(
      FabricatorVerificationDraftLocalDataSource.new,
    );
  }
  if (!getIt.isRegistered<FabricatorVerificationDraftRepository>()) {
    getIt.registerLazySingleton<FabricatorVerificationDraftRepository>(
      () => FabricatorVerificationDraftRepositoryImpl(
        getIt<FabricatorVerificationDraftLocalDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<AuthSessionRepository>()) {
    getIt.registerLazySingleton<AuthSessionRepository>(
      () => AuthenticationRepository.instance,
    );
  }
  if (!getIt.isRegistered<AuthRouteRepository>()) {
    getIt.registerLazySingleton<AuthRouteRepository>(
      FirestoreAuthRouteRepository.new,
    );
  }
  if (!getIt.isRegistered<FabricatorVerificationRepository>()) {
    getIt.registerLazySingleton<FabricatorVerificationRepository>(
      FabricatorVerificationRepositoryImpl.new,
    );
  }
  if (!getIt.isRegistered<FabricatorGuestProfileRemoteDataSource>()) {
    getIt.registerLazySingleton<FabricatorGuestProfileRemoteDataSource>(
      FabricatorGuestProfileRemoteDataSource.new,
    );
  }
  if (!getIt.isRegistered<FabricatorGuestProfileRepository>()) {
    getIt.registerLazySingleton<FabricatorGuestProfileRepository>(
      () => FabricatorGuestProfileRepositoryImpl(
        getIt<FabricatorGuestProfileRemoteDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<ResolveStartupTargetUseCase>()) {
    getIt.registerLazySingleton<ResolveStartupTargetUseCase>(
      () => ResolveStartupTargetUseCase(
        localStorageService: getIt<LocalStorageService>(),
        authenticationRepository: getIt<AuthSessionRepository>(),
        authRouteRepository: getIt<AuthRouteRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorAuthSessionUseCase>()) {
    getIt.registerLazySingleton<FabricatorAuthSessionUseCase>(
      () => FabricatorAuthSessionUseCase(
        getIt<LocalStorageService>(),
        getIt<AuthSessionRepository>(),
        getIt<AuthRouteRepository>(),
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
  if (!getIt.isRegistered<LoadFabricatorVerificationDraftUseCase>()) {
    getIt.registerLazySingleton<LoadFabricatorVerificationDraftUseCase>(
      () => LoadFabricatorVerificationDraftUseCase(
        getIt<FabricatorVerificationDraftRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<SavePendingPhoneVerificationUseCase>()) {
    getIt.registerLazySingleton<SavePendingPhoneVerificationUseCase>(
      () => SavePendingPhoneVerificationUseCase(getIt<AuthFlowRepository>()),
    );
  }
  if (!getIt.isRegistered<SaveFabricatorVerificationDraftUseCase>()) {
    getIt.registerLazySingleton<SaveFabricatorVerificationDraftUseCase>(
      () => SaveFabricatorVerificationDraftUseCase(
        getIt<FabricatorVerificationDraftRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<UpdatePendingPhoneVerificationUseCase>()) {
    getIt.registerLazySingleton<UpdatePendingPhoneVerificationUseCase>(
      () => UpdatePendingPhoneVerificationUseCase(getIt<AuthFlowRepository>()),
    );
  }
  if (!getIt.isRegistered<UpdatePendingPhoneVerificationHybridStateUseCase>()) {
    getIt.registerLazySingleton<
      UpdatePendingPhoneVerificationHybridStateUseCase
    >(
      () => UpdatePendingPhoneVerificationHybridStateUseCase(
        getIt<AuthFlowRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<ClearFabricatorVerificationDraftUseCase>()) {
    getIt.registerLazySingleton<ClearFabricatorVerificationDraftUseCase>(
      () => ClearFabricatorVerificationDraftUseCase(
        getIt<FabricatorVerificationDraftRepository>(),
      ),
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
      () => ResolvePostAuthRouteUseCase(getIt<AuthRouteRepository>()),
    );
  }
  if (!getIt.isRegistered<ResetNonFabricatorAuthSessionUseCase>()) {
    getIt.registerLazySingleton<ResetNonFabricatorAuthSessionUseCase>(
      () => ResetNonFabricatorAuthSessionUseCase(
        getIt<AuthSessionRepository>(),
        getIt<AuthRouteRepository>(),
        getIt<SetAuthLoggedInUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<SignInWithPhonePasswordUseCase>()) {
    getIt.registerLazySingleton<SignInWithPhonePasswordUseCase>(
      () => SignInWithPhonePasswordUseCase(getIt<AuthSessionRepository>()),
    );
  }
  if (!getIt.isRegistered<RequestHybridOtpUseCase>()) {
    getIt.registerLazySingleton<RequestHybridOtpUseCase>(
      () => RequestHybridOtpUseCase(getIt<AuthSessionRepository>()),
    );
  }
  if (!getIt.isRegistered<VerifyHybridOtpUseCase>()) {
    getIt.registerLazySingleton<VerifyHybridOtpUseCase>(
      () => VerifyHybridOtpUseCase(getIt<AuthSessionRepository>()),
    );
  }
  if (!getIt.isRegistered<SignInWithCustomTokenUseCase>()) {
    getIt.registerLazySingleton<SignInWithCustomTokenUseCase>(
      () => SignInWithCustomTokenUseCase(getIt<AuthSessionRepository>()),
    );
  }
  if (!getIt.isRegistered<SubmitFabricatorVerificationUseCase>()) {
    getIt.registerLazySingleton<SubmitFabricatorVerificationUseCase>(
      () => SubmitFabricatorVerificationUseCase(
        getIt<FabricatorVerificationRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<CompleteGuestFabricatorProfileUseCase>()) {
    getIt.registerLazySingleton<CompleteGuestFabricatorProfileUseCase>(
      () => CompleteGuestFabricatorProfileUseCase(
        getIt<FabricatorGuestProfileRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<SubmitSignInUseCase>()) {
    getIt.registerLazySingleton<SubmitSignInUseCase>(
      () => SubmitSignInUseCase(
        getIt<SignInWithPhonePasswordUseCase>(),
        getIt<SetAuthLoggedInUseCase>(),
        getIt<ResolvePostAuthRouteUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<ValidateVerificationLicenseUseCase>()) {
    getIt.registerLazySingleton<ValidateVerificationLicenseUseCase>(
      ValidateVerificationLicenseUseCase.new,
    );
  }
  if (!getIt.isRegistered<ResolvePhoneEntryRouteContextUseCase>()) {
    getIt.registerLazySingleton<ResolvePhoneEntryRouteContextUseCase>(
      ResolvePhoneEntryRouteContextUseCase.new,
    );
  }
  if (!getIt.isRegistered<ResolveOtpVerificationRouteContextUseCase>()) {
    getIt.registerLazySingleton<ResolveOtpVerificationRouteContextUseCase>(
      ResolveOtpVerificationRouteContextUseCase.new,
    );
  }
  if (!getIt.isRegistered<StartPhoneVerificationUseCase>()) {
    getIt.registerLazySingleton<StartPhoneVerificationUseCase>(
      () => StartPhoneVerificationUseCase(
        getIt<SaveAuthSignUpDraftUseCase>(),
        getIt<SavePendingPhoneVerificationUseCase>(),
        getIt<RequestHybridOtpUseCase>(),
        getIt<ResetNonFabricatorAuthSessionUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<RestorePendingPhoneAuthUseCase>()) {
    getIt.registerLazySingleton<RestorePendingPhoneAuthUseCase>(
      () => RestorePendingPhoneAuthUseCase(
        getIt<LoadPendingPhoneVerificationUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<SubmitOtpVerificationUseCase>()) {
    getIt.registerLazySingleton<SubmitOtpVerificationUseCase>(
      () => SubmitOtpVerificationUseCase(
        getIt<VerifyHybridOtpUseCase>(),
        getIt<SignInWithCustomTokenUseCase>(),
        getIt<ClearPendingPhoneVerificationUseCase>(),
        getIt<SetAuthLoggedInUseCase>(),
        getIt<ResolvePostAuthRouteUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<ResendPhoneOtpUseCase>()) {
    getIt.registerLazySingleton<ResendPhoneOtpUseCase>(
      () => ResendPhoneOtpUseCase(
        getIt<RequestHybridOtpUseCase>(),
        getIt<UpdatePendingPhoneVerificationHybridStateUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<PhoneEntryCubit>()) {
    getIt.registerFactory<PhoneEntryCubit>(
      () => PhoneEntryCubit(
        getIt<LoadAuthSignUpDraftUseCase>(),
        getIt<StartPhoneVerificationUseCase>(),
        getIt<RestorePendingPhoneAuthUseCase>(),
        getIt<ClearPendingPhoneVerificationUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<OtpVerificationCubit>()) {
    getIt.registerFactory<OtpVerificationCubit>(
      () => OtpVerificationCubit(
        getIt<LoadAuthSignUpDraftUseCase>(),
        getIt<SubmitOtpVerificationUseCase>(),
        getIt<ResendPhoneOtpUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<AuthSignInCubit>()) {
    getIt.registerFactory<AuthSignInCubit>(
      () => AuthSignInCubit(getIt<SubmitSignInUseCase>()),
    );
  }
  if (!getIt.isRegistered<FabricatorVerificationCubit>()) {
    getIt.registerFactory<FabricatorVerificationCubit>(
      () => FabricatorVerificationCubit(
        getIt<SubmitFabricatorVerificationUseCase>(),
        getIt<ValidateVerificationLicenseUseCase>(),
        clearDraft: getIt<ClearFabricatorVerificationDraftUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<SplashCubit>()) {
    getIt.registerFactory<SplashCubit>(
      () => SplashCubit(getIt<ResolveStartupTargetUseCase>()),
    );
  }
  if (!getIt.isRegistered<DesignerAccessCubit>()) {
    getIt.registerFactory<DesignerAccessCubit>(
      () => DesignerAccessCubit(getIt<ResolveDesignerAccessUseCase>()),
    );
  }
  if (!getIt.isRegistered<ProfessionalAccessCubit>()) {
    getIt.registerFactory<ProfessionalAccessCubit>(
      () => ProfessionalAccessCubit(getIt<ResolveProfessionalAccessUseCase>()),
    );
  }
}

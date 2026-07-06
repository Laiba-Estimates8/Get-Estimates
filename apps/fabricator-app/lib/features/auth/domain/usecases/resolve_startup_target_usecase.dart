import 'package:app/core/services/firebase_app_bootstrap.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/entities/startup_target.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';

class ResolveStartupTargetUseCase {
  ResolveStartupTargetUseCase({
    required LocalStorageService localStorageService,
    required AuthSessionRepository authenticationRepository,
    required AuthRouteRepository authRouteRepository,
  }) : _localStorageService = localStorageService,
       _authenticationRepository = authenticationRepository,
       _authRouteRepository = authRouteRepository;

  final LocalStorageService _localStorageService;
  final AuthSessionRepository _authenticationRepository;
  final AuthRouteRepository _authRouteRepository;

  Future<StartupTarget> call() async {
    var target = const StartupTarget(route: AppRouter.onboardingTwo);

    await _localStorageService.ensureInitialized();
    final seenOnboarding = _localStorageService.hasSeenOnboarding;

    if (seenOnboarding) {
      await _localStorageService.clearExpiredPendingPhoneAuth();
      final pendingPhoneAuth = _localStorageService.getPendingPhoneAuth();
      if (pendingPhoneAuth != null) {
        await _localStorageService.setIsLoggedIn(false);
        return pendingPhoneAuth.hasVerificationId
            ? StartupTarget(
                route: AppRouter.loginSignupFiveOtpVerification,
                arguments: pendingPhoneAuth.toRouteArguments(),
              )
            : StartupTarget(
                route: AppRouter.loginSignupFourPhoneNumber,
                arguments: pendingPhoneAuth.toRouteArguments(),
              );
      }
    }

    await FirebaseAppBootstrap.firebaseReady.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );

    final firebaseUser = _authenticationRepository.currentUser;

    if (!seenOnboarding) {
      await _localStorageService.setIsLoggedIn(firebaseUser != null);
      target = const StartupTarget(route: AppRouter.onboardingTwo);
    } else if (firebaseUser == null) {
      await _localStorageService.setIsLoggedIn(false);
      target = const StartupTarget(route: AppRouter.fabricatorInterface);
    } else {
      await _localStorageService.clearPendingPhoneAuth();
      await _localStorageService.setIsLoggedIn(true);
      final accessState = await _authRouteRepository.accessStateForCurrentUser(
        uid: firebaseUser.uid,
      );
      target = switch (accessState) {
        FabricatorAuthAccessState.guest => const StartupTarget(
          route: AppRouter.fabricatorInterface,
        ),
        FabricatorAuthAccessState.pendingOtp => const StartupTarget(
          route: AppRouter.fabricatorInterface,
        ),
        FabricatorAuthAccessState.verificationRequired => const StartupTarget(
          route: AppRouter.fabricatorInterface,
          arguments: <String, dynamic>{'showVerificationRequiredSheet': true},
        ),
        FabricatorAuthAccessState.approvalPending => const StartupTarget(
          route: AppRouter.fabricatorInterface,
          arguments: <String, dynamic>{'showApprovalPendingSheet': true},
        ),
        FabricatorAuthAccessState.approvalRejected => const StartupTarget(
          route: AppRouter.fabricatorInterface,
          arguments: <String, dynamic>{'showApprovalRejectedSheet': true},
        ),
        FabricatorAuthAccessState.approved => const StartupTarget(
          route: AppRouter.fabricatorInterface,
        ),
      };
    }

    return target;
  }
}

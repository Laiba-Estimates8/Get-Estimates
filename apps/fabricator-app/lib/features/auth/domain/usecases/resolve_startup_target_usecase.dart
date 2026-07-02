import 'package:app/core/services/firebase_app_bootstrap.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_user_state_repository.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/data/repositories/authentication_repository.dart';
import 'package:app/features/auth/domain/entities/startup_target.dart';

class ResolveStartupTargetUseCase {
  ResolveStartupTargetUseCase({
    required LocalStorageService localStorageService,
    required AuthenticationRepository authenticationRepository,
    required FabricatorUserStateRepository fabricatorUserStateRepository,
  }) : _localStorageService = localStorageService,
       _authenticationRepository = authenticationRepository,
       _fabricatorUserStateRepository = fabricatorUserStateRepository;

  final LocalStorageService _localStorageService;
  final AuthenticationRepository _authenticationRepository;
  final FabricatorUserStateRepository _fabricatorUserStateRepository;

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
      target = const StartupTarget(route: AppRouter.loginSignupOne);
    } else {
      await _localStorageService.clearPendingPhoneAuth();
      await _localStorageService.setIsLoggedIn(true);
      target = StartupTarget(
        route: await _fabricatorUserStateRepository.routeForCurrentUser(
          uid: firebaseUser.uid,
        ),
      );
    }

    return target;
  }
}


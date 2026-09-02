import 'package:app/core/services/firebase_app_bootstrap.dart';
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
    var target = const StartupTarget(
      destination: StartupDestination.onboarding,
    );

    await _localStorageService.ensureInitialized();
    final seenOnboarding = _localStorageService.hasSeenOnboarding;

    if (seenOnboarding) {
      await _localStorageService.clearExpiredPendingPhoneAuth();
      final pendingPhoneAuth = _localStorageService.getPendingPhoneAuth();
      if (pendingPhoneAuth != null) {
        await _localStorageService.setIsLoggedIn(false);
        return StartupTarget(
          destination: resolveSignedOutStartupDestination(
            hasSeenOnboarding: seenOnboarding,
<<<<<<< HEAD
            hasAuthenticatedAccount:
                _localStorageService.hasAuthenticatedAccount,
=======
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
            role: _localStorageService.selectedAuthRole,
          ),
        );
      }
    }

    await FirebaseAppBootstrap.firebaseReady;
    if (FirebaseAppBootstrap.status == FirebaseBootstrapStatus.failed) {
      throw FirebaseBootstrapException(
        FirebaseAppBootstrap.failureCode ?? 'firebase-initialization-failed',
      );
    }
    if (FirebaseAppBootstrap.status == FirebaseBootstrapStatus.unsupported) {
      final destination = resolveSignedOutStartupDestination(
        hasSeenOnboarding: seenOnboarding,
<<<<<<< HEAD
        hasAuthenticatedAccount: _localStorageService.hasAuthenticatedAccount,
=======
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
        role: _localStorageService.selectedAuthRole,
      );
      return StartupTarget(destination: destination);
    }

    final firebaseUser = _authenticationRepository.currentUser;
    if (firebaseUser != null) {
      await _localStorageService.setHasAuthenticatedAccount(true);
    }

    if (!seenOnboarding) {
      await _localStorageService.setIsLoggedIn(firebaseUser != null);
      target = const StartupTarget(destination: StartupDestination.onboarding);
    } else if (firebaseUser == null) {
      await _localStorageService.setIsLoggedIn(false);
      target = StartupTarget(
        destination: resolveSignedOutStartupDestination(
          hasSeenOnboarding: seenOnboarding,
<<<<<<< HEAD
          hasAuthenticatedAccount: _localStorageService.hasAuthenticatedAccount,
=======
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
          role: _localStorageService.selectedAuthRole,
        ),
      );
    } else {
      await _localStorageService.clearPendingPhoneAuth();
      await _localStorageService.setIsLoggedIn(true);
      final accessState = await _authRouteRepository.accessStateForCurrentUser(
        uid: firebaseUser.uid,
      );
      target = switch (accessState) {
        FabricatorAuthAccessState.guest => const StartupTarget(
          destination: StartupDestination.homePreview,
        ),
        FabricatorAuthAccessState.pendingOtp => const StartupTarget(
          destination: StartupDestination.homePreview,
        ),
        FabricatorAuthAccessState.verificationRequired => const StartupTarget(
          destination: StartupDestination.homePreview,
        ),
        FabricatorAuthAccessState.approvalPending => const StartupTarget(
          destination: StartupDestination.homePreview,
        ),
        FabricatorAuthAccessState.approvalRejected => const StartupTarget(
          destination: StartupDestination.homePreview,
        ),
        FabricatorAuthAccessState.approved => StartupTarget(
          destination: StartupDestination.homePreview,
          resumePendingIntent:
              _localStorageService.getPendingFabricatorAuthIntent() != null,
        ),
      };
    }

    return target;
  }
}

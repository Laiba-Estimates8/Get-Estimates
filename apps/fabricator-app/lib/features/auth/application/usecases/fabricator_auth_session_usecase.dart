import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FabricatorAuthSessionUseCase {
  FabricatorAuthSessionUseCase(
    this._localStorageService,
    this._authSessionRepository,
    this._authRouteRepository,
  );

  final LocalStorageService _localStorageService;
  final AuthSessionRepository _authSessionRepository;
  final AuthRouteRepository _authRouteRepository;

  bool get isAuthenticated => _authSessionRepository.currentUser != null;

  User? get authenticatedUser => _authSessionRepository.currentUser;

  Stream<User?> get authenticatedUserChanges =>
      _authSessionRepository.authStateChanges;

  Future<FabricatorAuthAccessState> currentAccessState({
    User? currentUser,
  }) async {
    await _localStorageService.ensureInitialized();
    final pendingPhoneAuth = _localStorageService.getPendingPhoneAuth();
    if (pendingPhoneAuth != null) {
      return FabricatorAuthAccessState.pendingOtp;
    }

    final user = currentUser ?? _authSessionRepository.currentUser;
    if (user == null) {
      return FabricatorAuthAccessState.guest;
    }

    final route = await _authRouteRepository.routeForCurrentUser(uid: user.uid);
    if (route == AppRouter.fabricatorInterface) {
      return FabricatorAuthAccessState.approved;
    }
    if (route == AppRouter.fabricatorApprovalPending) {
      return FabricatorAuthAccessState.verificationPending;
    }
    return FabricatorAuthAccessState.verificationRequired;
  }
}

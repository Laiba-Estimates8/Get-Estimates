import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';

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

  AuthSessionUser? get authenticatedUser => _authSessionRepository.currentUser;

  Stream<AuthSessionUser?> get authenticatedUserChanges =>
      _authSessionRepository.authStateChanges;

  Future<FabricatorAuthAccessState> currentAccessState({
    AuthSessionUser? currentUser,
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

    return _authRouteRepository.accessStateForCurrentUser(uid: user.uid);
  }
}

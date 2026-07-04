import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';

class ResetNonFabricatorAuthSessionUseCase {
  ResetNonFabricatorAuthSessionUseCase(
    this._authSessionRepository,
    this._authRouteRepository,
    this._setAuthLoggedIn,
  );

  final AuthSessionRepository _authSessionRepository;
  final AuthRouteRepository _authRouteRepository;
  final SetAuthLoggedInUseCase _setAuthLoggedIn;

  Future<bool> call() async {
    final user = _authSessionRepository.currentUser;
    if (user == null) {
      return false;
    }

    final accessState = await _authRouteRepository.accessStateForCurrentUser(
      uid: user.uid,
    );
    if (accessState != FabricatorAuthAccessState.guest) {
      return false;
    }

    await _authSessionRepository.signOut();
    await _setAuthLoggedIn(false);
    return true;
  }
}

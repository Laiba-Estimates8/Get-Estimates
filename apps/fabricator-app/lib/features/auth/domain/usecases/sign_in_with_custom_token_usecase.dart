import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';

class SignInWithCustomTokenUseCase {
  SignInWithCustomTokenUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<void> call(String token) {
    return _repository.signInWithCustomToken(token);
  }
}

import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SignInWithCustomTokenUseCase {
  SignInWithCustomTokenUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<UserCredential> call(String token) {
    return _repository.signInWithCustomToken(token);
  }
}

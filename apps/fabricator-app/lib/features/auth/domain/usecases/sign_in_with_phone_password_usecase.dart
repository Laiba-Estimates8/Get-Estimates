import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SignInWithPhonePasswordUseCase {
  SignInWithPhonePasswordUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<UserCredential> call({
    required String tenDigitLocalPhone,
    required String password,
  }) {
    return _repository.signInWithPhonePassword(
      tenDigitLocalPhone: tenDigitLocalPhone,
      password: password,
    );
  }
}

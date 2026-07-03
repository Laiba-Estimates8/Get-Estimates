import 'package:app/features/auth/data/repositories/authentication_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SignInWithPhonePasswordUseCase {
  SignInWithPhonePasswordUseCase(this._repository);

  final AuthenticationRepository _repository;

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

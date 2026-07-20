import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';

class SignInWithPhonePasswordUseCase {
  SignInWithPhonePasswordUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<void> call({
    required String tenDigitLocalPhone,
    required String password,
  }) {
    return _repository.signInWithPhonePassword(
      tenDigitLocalPhone: tenDigitLocalPhone,
      password: password,
    );
  }
}

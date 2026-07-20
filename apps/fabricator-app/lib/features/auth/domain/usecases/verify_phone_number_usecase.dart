import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';

class VerifyPhoneNumberUseCase {
  VerifyPhoneNumberUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<void> call({
    required String phoneNumber,
    Duration timeout = const Duration(seconds: 60),
    required AuthPhoneVerificationCompleted verificationCompleted,
    required AuthPhoneVerificationFailed verificationFailed,
    required AuthPhoneCodeSent codeSent,
    required AuthPhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    int? forceResendingToken,
  }) {
    return _repository.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: timeout,
      verificationCompleted: verificationCompleted,
      verificationFailed: verificationFailed,
      codeSent: codeSent,
      codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
      forceResendingToken: forceResendingToken,
    );
  }
}

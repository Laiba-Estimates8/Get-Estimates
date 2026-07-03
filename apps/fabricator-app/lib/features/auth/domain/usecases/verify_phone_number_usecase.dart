import 'package:app/features/auth/data/repositories/authentication_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VerifyPhoneNumberUseCase {
  VerifyPhoneNumberUseCase(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call({
    required String phoneNumber,
    Duration timeout = const Duration(seconds: 60),
    required PhoneVerificationCompleted verificationCompleted,
    required PhoneVerificationFailed verificationFailed,
    required PhoneCodeSent codeSent,
    required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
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

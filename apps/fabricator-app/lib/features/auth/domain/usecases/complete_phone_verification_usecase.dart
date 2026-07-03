import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CompletePhoneVerificationUseCase {
  CompletePhoneVerificationUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<User> call({
    required PhoneAuthCredential credential,
    required String phoneNumber,
    String? fullNameFromSignup,
    String? signUpPassword,
    bool linkCurrentUser = false,
    bool fallbackToSignInIfCurrentUserMissing = false,
  }) {
    return _repository.completePhoneVerification(
      credential: credential,
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
      signUpPassword: signUpPassword,
      linkCurrentUser: linkCurrentUser,
      fallbackToSignInIfCurrentUserMissing:
          fallbackToSignInIfCurrentUserMissing,
    );
  }
}

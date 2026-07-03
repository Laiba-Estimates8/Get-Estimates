import 'package:app/features/auth/domain/entities/phone_verification_completion.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CompletePhoneVerificationUseCase {
  CompletePhoneVerificationUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<PhoneVerificationCompletion> call({
    required PhoneAuthCredential credential,
    required String phoneNumber,
    String? fullNameFromSignup,
    String? cityFromSignup,
    String? signUpPassword,
    bool linkCurrentUser = false,
    bool fallbackToSignInIfCurrentUserMissing = false,
  }) {
    return _repository.completePhoneVerification(
      credential: credential,
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
      cityFromSignup: cityFromSignup,
      signUpPassword: signUpPassword,
      linkCurrentUser: linkCurrentUser,
      fallbackToSignInIfCurrentUserMissing:
          fallbackToSignInIfCurrentUserMissing,
    );
  }
}

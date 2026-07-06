import 'package:app/features/auth/domain/entities/phone_verification_completion.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';

class FinalizeVerifiedOtpSessionUseCase {
  FinalizeVerifiedOtpSessionUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<PhoneVerificationCompletion> call({
    required String phoneNumber,
    String? fullNameFromSignup,
    String? cityFromSignup,
    String? signUpPassword,
  }) {
    return _repository.finalizeVerifiedOtpSession(
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullNameFromSignup,
      cityFromSignup: cityFromSignup,
      signUpPassword: signUpPassword,
    );
  }
}

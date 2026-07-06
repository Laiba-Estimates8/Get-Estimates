import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';

class CompleteHomeownerGuestProfileUseCase {
  CompleteHomeownerGuestProfileUseCase(this._repository);

  final HomeownerAuthRepository _repository;

  Future<OtpAuthResolution> call({
    required String phoneNumber,
    required String fullName,
    required String city,
  }) {
    return _repository.finalizeOtpAuth(
      OtpAuthFinalizeRequest(
        flow: HomeownerOtpAuthFlow.signup,
        phoneE164: phoneNumber,
        signupDraft: OtpSignupDraft(
          fullName: fullName,
          city: city,
        ),
      ),
    );
  }
}

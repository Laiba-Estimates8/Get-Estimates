import 'package:app/features/auth/application/models/hybrid_otp_verification_result.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';

class VerifyHybridOtpUseCase {
  VerifyHybridOtpUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<HybridOtpVerificationResult> call({
    required String sessionId,
    required String otp,
    required String phoneNumber,
    required String flow,
    required String requestedRole,
    required bool allowProfileCompletion,
    String? fullName,
    String? city,
  }) {
    return _repository.verifyHybridOtp(
      sessionId: sessionId,
      otp: otp,
      phoneNumber: phoneNumber,
      flow: flow,
      requestedRole: requestedRole,
      allowProfileCompletion: allowProfileCompletion,
      fullName: fullName,
      city: city,
    );
  }
}

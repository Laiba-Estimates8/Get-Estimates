import 'package:app/features/auth/application/models/homeowner_otp_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_failure.dart';

class SubmitHomeownerOtpVerificationUseCase {
  SubmitHomeownerOtpVerificationUseCase(this._repository);

  final HomeownerAuthRepository _repository;

  Future<HomeownerOtpResult> call({
    required String otp,
    required String channel,
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
    String? verificationId,
    String? sessionId,
  }) async {
    if (channel == 'whatsapp') {
      final resolvedSessionId = (sessionId ?? '').trim();
      if (resolvedSessionId.isEmpty) {
        throw const HomeownerOtpException(
          reason: HomeownerOtpFailureReason.otpExpired,
          code: 'session-expired',
        );
      }
      final result = await _repository.verifyHybridOtp(
        sessionId: resolvedSessionId,
        otp: otp,
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: fullName,
        city: city,
        allowProfileCompletion: allowProfileCompletion,
      );
      if (result.hasCustomToken) {
        await _repository.signInWithCustomToken(result.customToken!);
      }
      if (result.resolution != null) {
        return HomeownerOtpResult(
          message: result.message,
          resolution: result.resolution,
        );
      }
    } else {
      final resolvedVerificationId = (verificationId ?? '').trim();
      if (resolvedVerificationId.isEmpty) {
        throw const HomeownerOtpException(
          reason: HomeownerOtpFailureReason.otpExpired,
          code: 'session-expired',
        );
      }
      final credential = _repository.createPhoneCredential(
        verificationId: resolvedVerificationId,
        smsCode: otp,
      );
      await _repository.signInWithPhoneCredential(credential);
    }

    final resolution = await _repository.finalizeOtpAuth(
      OtpAuthFinalizeRequest(
        flow: flow,
        phoneE164: phoneNumber,
        signupDraft: flow == HomeownerOtpAuthFlow.signup
            ? OtpSignupDraft(fullName: fullName, city: city)
            : null,
        allowProfileCompletion:
            flow == HomeownerOtpAuthFlow.signin && allowProfileCompletion,
      ),
    );

    return HomeownerOtpResult(
      message: 'OTP verified successfully.',
      resolution: resolution,
    );
  }
}

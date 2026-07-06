import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/data/models/pending_phone_verification_model.dart';
import 'package:app/features/auth/domain/entities/pending_phone_verification.dart';

extension PendingPhoneAuthSessionMapper on PendingPhoneAuthSession {
  PendingPhoneVerificationModel toModel() {
    return PendingPhoneVerificationModel(
      phoneNumber: phoneNumber,
      flow: flow,
      fullName: fullName,
      city: city,
      startedAtMs: startedAtMs,
      allowProfileCompletion: allowProfileCompletion,
      channel: channel,
      cooldownSeconds: cooldownSeconds,
      resendAttempt: resendAttempt,
      phoneFallbackUnlocked: phoneFallbackUnlocked,
      sessionId: sessionId,
      verificationId: verificationId,
    );
  }
}

extension PendingPhoneVerificationModelMapper on PendingPhoneVerificationModel {
  PendingPhoneVerification toEntity() {
    return PendingPhoneVerification(
      phoneNumber: phoneNumber,
      flow: flow,
      fullName: fullName,
      city: city,
      startedAtMs: startedAtMs,
      allowProfileCompletion: allowProfileCompletion,
      channel: channel,
      cooldownSeconds: cooldownSeconds,
      resendAttempt: resendAttempt,
      phoneFallbackUnlocked: phoneFallbackUnlocked,
      sessionId: sessionId,
      verificationId: verificationId,
    );
  }
}

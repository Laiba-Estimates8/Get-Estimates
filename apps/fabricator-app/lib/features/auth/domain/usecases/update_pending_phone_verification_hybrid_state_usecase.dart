import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class UpdatePendingPhoneVerificationHybridStateUseCase {
  UpdatePendingPhoneVerificationHybridStateUseCase(this._repository);

  final AuthFlowRepository _repository;

  Future<void> call({
    String? channel,
    String? sessionId,
    int? cooldownSeconds,
    int? resendAttempt,
    bool? phoneFallbackUnlocked,
    String? verificationId,
  }) {
    return _repository.updatePendingPhoneVerificationHybridState(
      channel: channel,
      sessionId: sessionId,
      cooldownSeconds: cooldownSeconds,
      resendAttempt: resendAttempt,
      phoneFallbackUnlocked: phoneFallbackUnlocked,
      verificationId: verificationId,
    );
  }
}

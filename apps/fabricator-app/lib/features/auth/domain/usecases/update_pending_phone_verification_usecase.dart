import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class UpdatePendingPhoneVerificationUseCase {
  UpdatePendingPhoneVerificationUseCase(this._repository);

  final AuthFlowRepository _repository;

  Future<void> call(String verificationId) {
    return _repository.updatePendingPhoneVerificationId(verificationId);
  }
}

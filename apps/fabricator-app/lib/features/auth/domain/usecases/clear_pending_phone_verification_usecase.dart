import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class ClearPendingPhoneVerificationUseCase {
  ClearPendingPhoneVerificationUseCase(this._repository);

  final AuthFlowRepository _repository;

  Future<void> call() => _repository.clearPendingPhoneVerification();
}

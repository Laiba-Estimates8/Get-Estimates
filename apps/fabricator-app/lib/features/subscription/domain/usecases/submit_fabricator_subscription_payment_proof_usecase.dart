import 'package:app/core/result/result.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_subscription_repository.dart';

class SubmitFabricatorSubscriptionPaymentProofUseCase {
  const SubmitFabricatorSubscriptionPaymentProofUseCase(this._repository);

  final FabricatorSubscriptionRepository _repository;

  Future<Result<void>> call({
    required String planId,
    required String planLabel,
    required String planInterval,
    required int amountPkr,
    required String payerName,
    required String localImagePath,
  }) {
    return _repository.submitPaymentProof(
      planId: planId,
      planLabel: planLabel,
      planInterval: planInterval,
      amountPkr: amountPkr,
      payerName: payerName,
      localImagePath: localImagePath,
    );
  }
}

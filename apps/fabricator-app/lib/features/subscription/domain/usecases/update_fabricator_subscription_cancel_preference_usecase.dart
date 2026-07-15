import 'package:app/core/result/result.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_subscription_repository.dart';

class UpdateFabricatorSubscriptionCancelPreferenceUseCase {
  const UpdateFabricatorSubscriptionCancelPreferenceUseCase(this._repository);

  final FabricatorSubscriptionRepository _repository;

  Future<Result<void>> call(bool enabled) {
    return _repository.updateCancelAtPeriodEnd(enabled);
  }
}

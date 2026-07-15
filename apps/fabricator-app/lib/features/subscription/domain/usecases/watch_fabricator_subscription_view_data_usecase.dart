import 'package:app/core/result/result.dart';
import 'package:app/features/subscription/domain/entities/fabricator_subscription_view_data.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_subscription_repository.dart';

class WatchFabricatorSubscriptionViewDataUseCase {
  const WatchFabricatorSubscriptionViewDataUseCase(this._repository);

  final FabricatorSubscriptionRepository _repository;

  Stream<Result<FabricatorSubscriptionViewData>> call() {
    return _repository.watchViewData();
  }
}

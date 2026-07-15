import 'package:app/core/result/result.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_subscription_repository.dart';

class EnsureFabricatorSubscriptionRecordUseCase {
  const EnsureFabricatorSubscriptionRecordUseCase(this._repository);

  final FabricatorSubscriptionRepository _repository;

  Future<Result<void>> call() => _repository.ensureSubscriptionRecord();
}

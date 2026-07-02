import 'package:app/features/estimates/shared/domain/entities/saved_estimates_state.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';

class WatchSavedEstimatesStateUseCase {
  const WatchSavedEstimatesStateUseCase(this._repository);

  final SavedEstimatesRepository _repository;

  Stream<SavedEstimatesStateEntity> call() {
    return _repository.watchState();
  }
}

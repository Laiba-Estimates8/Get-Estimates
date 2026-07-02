import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';

class ClearSavedEstimatesGlowUseCase {
  const ClearSavedEstimatesGlowUseCase(this._repository);

  final SavedEstimatesRepository _repository;

  Future<void> call() {
    return _repository.clearGlow();
  }
}

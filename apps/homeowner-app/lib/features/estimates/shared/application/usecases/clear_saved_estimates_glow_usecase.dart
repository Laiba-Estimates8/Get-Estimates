import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';

class ClearSavedEstimatesGlowUseCase {
  ClearSavedEstimatesGlowUseCase(this._repository);

  final SavedEstimatesRepository _repository;

  void call() => _repository.clearGlow();
}

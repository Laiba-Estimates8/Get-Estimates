import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';

class SaveSavedEstimateUseCase {
  const SaveSavedEstimateUseCase(this._repository);

  final SavedEstimatesRepository _repository;

  Future<void> call(EstimateDraft draft, {bool triggerGlow = true}) {
    return _repository.saveEstimate(draft, triggerGlow: triggerGlow);
  }
}

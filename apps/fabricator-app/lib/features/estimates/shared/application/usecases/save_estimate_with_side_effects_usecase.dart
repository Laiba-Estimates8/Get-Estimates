import 'package:app/features/estimates/shared/application/usecases/save_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_publish_repository.dart';

class SaveEstimateWithSideEffectsUseCase {
  const SaveEstimateWithSideEffectsUseCase(
    this._saveSavedEstimate,
    this._publishRepository,
  );

  final SaveSavedEstimateUseCase _saveSavedEstimate;
  final EstimatePublishRepository _publishRepository;

  Future<void> call(
    EstimateDraft draft, {
    required double total,
    bool triggerGlow = true,
  }) async {
    await _saveSavedEstimate(draft, triggerGlow: triggerGlow);
    await _publishRepository.saveEstimate(draft, total: total);
  }
}

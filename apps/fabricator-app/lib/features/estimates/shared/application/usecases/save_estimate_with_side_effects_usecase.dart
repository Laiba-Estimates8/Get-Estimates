import 'package:app/features/estimates/shared/application/usecases/save_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_publish_repository.dart';

class SaveEstimateWithSideEffectsUseCase {
  const SaveEstimateWithSideEffectsUseCase(
    this._saveSavedEstimate,
    this._publishRepository, {
    String? Function()? currentUserId,
  }) : _currentUserId = currentUserId;

  final SaveSavedEstimateUseCase _saveSavedEstimate;
  final EstimatePublishRepository _publishRepository;
  final String? Function()? _currentUserId;

  Future<void> call(
    EstimateDraft draft, {
    required double total,
    bool triggerGlow = true,
  }) async {
    final owner = _currentUserId?.call();
    void checkOwner() {
      if (_currentUserId != null &&
          (owner == null || owner != _currentUserId())) {
        throw StateError('Account changed. Please save the estimate again.');
      }
    }

    checkOwner();
    if (!total.isFinite || total < 0) throw ArgumentError.value(total, 'total');
    await _saveSavedEstimate(draft.withTotal(total), triggerGlow: triggerGlow);
    checkOwner();
    await _publishRepository.saveEstimate(draft, total: total);
    checkOwner();
  }
}

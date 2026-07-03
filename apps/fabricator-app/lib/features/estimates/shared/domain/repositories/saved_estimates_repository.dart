import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimates_state.dart';

abstract class SavedEstimatesRepository {
  Stream<SavedEstimatesStateEntity> watchState();

  Future<SavedEstimatesStateEntity> loadState();

  Future<void> saveEstimate(EstimateDraft draft, {bool triggerGlow = true});

  Future<bool> deleteEstimateByDesignId(String designId);

  Future<void> clearGlow();
}

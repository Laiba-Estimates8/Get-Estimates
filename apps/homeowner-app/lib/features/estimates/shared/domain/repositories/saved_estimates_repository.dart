import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';

abstract class SavedEstimatesRepository {
  bool get showGlow;

  Stream<List<SavedEstimate>> watchCurrentScopeEstimates();

  Stream<List<SavedEstimate>> watchSavedEstimatesForUser(String userId);

  Future<void> refreshCurrentScopeEstimates();

  Future<void> refreshSavedEstimatesForUser(String userId);

  Future<void> saveEstimate({
    required String designId,
    required String title,
    String? folderIconId,
    String? flowLabel,
    String? lengthText,
    String? heightText,
    String? pillarOption,
    String? previewImageAsset,
    String? productId,
    String? inspirationDesignId,
    String? productDescription,
    double? materialPricePerSqft,
    Map<String, dynamic>? detailPayload,
    bool triggerGlow = true,
  });

  Future<bool> deleteEstimateByDesignId(String designId);

  Stream<List<EstimateDraft>> watchCurrentScopeDrafts({String? flowType});

  Future<void> saveDraft({
    required String draftId,
    required String flowType,
    required String draftKey,
    required Map<String, dynamic> payload,
    String? linkedEstimateLocalId,
  });

  Future<void> deleteDraft(String draftId);

  void clearGlow();
}

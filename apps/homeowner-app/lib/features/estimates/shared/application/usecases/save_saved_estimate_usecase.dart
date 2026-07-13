import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';

class SaveSavedEstimateUseCase {
  SaveSavedEstimateUseCase(this._repository);

  final SavedEstimatesRepository _repository;

  Future<void> call({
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
  }) {
    return _repository.saveEstimate(
      designId: designId,
      title: title,
      folderIconId: folderIconId,
      flowLabel: flowLabel,
      lengthText: lengthText,
      heightText: heightText,
      pillarOption: pillarOption,
      previewImageAsset: previewImageAsset,
      productId: productId,
      inspirationDesignId: inspirationDesignId,
      productDescription: productDescription,
      materialPricePerSqft: materialPricePerSqft,
      detailPayload: detailPayload,
      triggerGlow: triggerGlow,
    );
  }
}

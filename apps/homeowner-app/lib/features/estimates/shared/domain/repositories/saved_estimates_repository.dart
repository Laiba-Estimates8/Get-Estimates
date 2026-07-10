import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';

abstract class SavedEstimatesRepository {
  List<SavedEstimate> get currentEstimates;

  bool get showGlow;

  void saveEstimate({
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
    bool triggerGlow = true,
  });

  bool deleteEstimateByDesignId(String designId);

  void clearGlow();
}

import 'package:app/features/estimates/shared/data/stores/saved_estimates_store.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';

class SavedEstimatesRepositoryImpl implements SavedEstimatesRepository {
  SavedEstimatesRepositoryImpl(this._store);

  final SavedEstimatesStore _store;

  @override
  void clearGlow() => _store.clearGlow();

  @override
  List<SavedEstimate> get currentEstimates => _store.estimatesListenable.value
      .map(
        (entry) => SavedEstimate(
          designId: entry.designId,
          title: entry.title,
          dateText: entry.dateText,
          folderIconId: entry.folderIconId,
          flowLabel: entry.flowLabel,
          lengthText: entry.lengthText,
          heightText: entry.heightText,
          pillarOption: entry.pillarOption,
          previewImageAsset: entry.previewImageAsset,
          productId: entry.productId,
          inspirationDesignId: entry.inspirationDesignId,
          productDescription: entry.productDescription,
          materialPricePerSqft: entry.materialPricePerSqft,
        ),
      )
      .toList(growable: false);

  @override
  bool deleteEstimateByDesignId(String designId) {
    return _store.deleteEstimateByDesignId(designId);
  }

  @override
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
  }) {
    _store.saveEstimate(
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
      triggerGlow: triggerGlow,
    );
  }

  @override
  bool get showGlow => _store.estimatesGlowListenable.value;
}

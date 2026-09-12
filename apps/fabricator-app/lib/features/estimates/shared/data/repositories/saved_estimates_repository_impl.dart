import 'package:app/features/estimates/shared/data/datasources/estimate_draft_local_datasource.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart';
import 'package:app/features/estimates/shared/data/models/estimate_draft_model.dart';
import 'package:app/features/estimates/shared/data/models/saved_estimate_model.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimates_state.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';

class SavedEstimatesRepositoryImpl implements SavedEstimatesRepository {
  SavedEstimatesRepositoryImpl(
    this._localDataSource,
    this._draftLocalDataSource,
  );

  final SavedEstimatesLocalDataSource _localDataSource;
  final EstimateDraftLocalDataSource _draftLocalDataSource;

  @override
  Future<void> clearGlow() {
    return _localDataSource.clearGlow();
  }

  @override
  Future<bool> deleteEstimateByDesignId(String designId) async {
    await _draftLocalDataSource.clearDraft(designId);
    return _localDataSource.deleteEstimateByDesignId(designId);
  }

  @override
  Future<SavedEstimatesStateEntity> loadState() async {
    return (await _localDataSource.loadState()).toEntity();
  }

  @override
  Future<void> saveEstimate(
    EstimateDraft draft, {
    bool triggerGlow = true,
  }) async {
    final draftModel = EstimateDraftModel.fromEntity(draft);
    await _draftLocalDataSource.saveDraft(draftModel);
    await _localDataSource.saveEstimate(
      SavedEstimateModel(
        designId: draft.designId,
        title: draft.title,
        dateText: '',
        folderIconId: draft.folderIconId,
        flowLabel: draft.flowLabel,
        lengthText: draft.lengthText,
        heightText: draft.heightText,
        pillarOption: draft.pillarOption,
        previewImageAsset: draft.previewImageAsset,
        productId: draft.productId,
        materialPricePerSqft: draft.materialPricePerSqft,
        totalPkr: draft.totalPkr,
        quantity: draft.quantity,
        windowEstimates: draft.windowEstimates,
      ),
      triggerGlow: triggerGlow,
    );
  }

  @override
  Stream<SavedEstimatesStateEntity> watchState() {
    return _localDataSource.watchState().map((state) => state.toEntity());
  }
}

import 'package:app/features/estimates/shared/data/datasources/estimate_draft_local_datasource.dart';
import 'package:app/features/estimates/shared/data/models/estimate_draft_model.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_draft_repository.dart';

class EstimateDraftRepositoryImpl implements EstimateDraftRepository {
  EstimateDraftRepositoryImpl(this._localDataSource);

  final EstimateDraftLocalDataSource _localDataSource;

  @override
  Future<void> clearDraft(String designId) {
    return _localDataSource.clearDraft(designId);
  }

  @override
  Future<EstimateDraft?> loadDraft(String designId) async {
    final model = await _localDataSource.loadDraft(designId);
    return model?.toEntity();
  }

  @override
  Future<void> saveDraft(EstimateDraft draft) {
    return _localDataSource.saveDraft(EstimateDraftModel.fromEntity(draft));
  }
}

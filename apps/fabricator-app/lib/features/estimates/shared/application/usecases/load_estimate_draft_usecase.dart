import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_draft_repository.dart';

class LoadEstimateDraftUseCase {
  const LoadEstimateDraftUseCase(this._repository);

  final EstimateDraftRepository _repository;

  Future<EstimateDraft?> call(String designId) {
    return _repository.loadDraft(designId);
  }
}

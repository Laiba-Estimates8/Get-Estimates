import 'package:app/features/estimates/shared/domain/repositories/estimate_draft_repository.dart';

class ClearEstimateDraftUseCase {
  const ClearEstimateDraftUseCase(this._repository);

  final EstimateDraftRepository _repository;

  Future<void> call(String designId) {
    return _repository.clearDraft(designId);
  }
}

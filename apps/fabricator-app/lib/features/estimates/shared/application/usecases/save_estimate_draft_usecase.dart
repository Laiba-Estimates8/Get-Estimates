import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_draft_repository.dart';

class SaveEstimateDraftUseCase {
  const SaveEstimateDraftUseCase(this._repository);

  final EstimateDraftRepository _repository;

  Future<void> call(EstimateDraft draft) {
    return _repository.saveDraft(draft);
  }
}

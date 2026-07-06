import 'package:app/features/auth/domain/entities/fabricator_verification_draft.dart';
import 'package:app/features/auth/domain/repositories/fabricator_verification_draft_repository.dart';

class SaveFabricatorVerificationDraftUseCase {
  SaveFabricatorVerificationDraftUseCase(this._repository);

  final FabricatorVerificationDraftRepository _repository;

  Future<void> call(FabricatorVerificationDraft draft) {
    return _repository.saveDraft(draft);
  }
}

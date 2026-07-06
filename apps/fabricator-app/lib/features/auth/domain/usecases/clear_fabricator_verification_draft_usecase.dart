import 'package:app/features/auth/domain/repositories/fabricator_verification_draft_repository.dart';

class ClearFabricatorVerificationDraftUseCase {
  ClearFabricatorVerificationDraftUseCase(this._repository);

  final FabricatorVerificationDraftRepository _repository;

  Future<void> call() {
    return _repository.clearDraft();
  }
}

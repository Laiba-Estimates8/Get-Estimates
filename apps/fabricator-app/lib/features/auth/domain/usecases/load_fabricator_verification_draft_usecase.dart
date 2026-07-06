import 'package:app/features/auth/domain/entities/fabricator_verification_draft.dart';
import 'package:app/features/auth/domain/repositories/fabricator_verification_draft_repository.dart';

class LoadFabricatorVerificationDraftUseCase {
  LoadFabricatorVerificationDraftUseCase(this._repository);

  final FabricatorVerificationDraftRepository _repository;

  Future<FabricatorVerificationDraft?> call() {
    return _repository.loadDraft();
  }
}

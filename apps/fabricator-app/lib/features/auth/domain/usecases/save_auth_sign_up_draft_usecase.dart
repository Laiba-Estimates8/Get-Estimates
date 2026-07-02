import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class SaveAuthSignUpDraftUseCase {
  SaveAuthSignUpDraftUseCase(this._repository);

  final AuthFlowRepository _repository;

  Future<void> call(AuthSignUpDraft draft) => _repository.saveDraft(draft);
}

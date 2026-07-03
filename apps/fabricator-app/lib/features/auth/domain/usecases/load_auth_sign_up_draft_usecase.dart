import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class LoadAuthSignUpDraftUseCase {
  LoadAuthSignUpDraftUseCase(this._repository);

  final AuthFlowRepository _repository;

  AuthSignUpDraft call() => _repository.loadDraft();
}

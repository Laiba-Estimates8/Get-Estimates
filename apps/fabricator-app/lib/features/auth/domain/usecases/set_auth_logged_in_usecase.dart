import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class SetAuthLoggedInUseCase {
  SetAuthLoggedInUseCase(this._repository);

  final AuthFlowRepository _repository;

  Future<void> call(bool value) async {
    await _repository.setLoggedIn(value);
    if (value) {
      await _repository.setHasAuthenticatedAccount(true);
    }
  }
}

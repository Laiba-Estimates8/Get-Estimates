import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class SetAuthLoggedInUseCase {
  SetAuthLoggedInUseCase(this._repository);

  final AuthFlowRepository _repository;

  Future<void> call(bool value) => _repository.setLoggedIn(value);
}

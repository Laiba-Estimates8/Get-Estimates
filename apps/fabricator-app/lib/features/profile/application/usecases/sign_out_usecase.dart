import 'package:app/core/result/result.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';

class SignOutUseCase {
  SignOutUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Result<void>> call() {
    return _repository.signOut();
  }
}

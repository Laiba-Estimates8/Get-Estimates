import 'package:app/core/result/result.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';

class UpdateProfilePhotoUseCase {
  UpdateProfilePhotoUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Result<void>> call(String localPath) {
    return _repository.updateCurrentProfilePhoto(localPath);
  }
}

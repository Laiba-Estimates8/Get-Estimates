import 'package:app/core/result/result.dart';
import 'package:app/features/profile/domain/entities/update_fabricator_profile_input.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';

class UpdateProfileUseCase {
  UpdateProfileUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Result<void>> call(UpdateFabricatorProfileInput input) {
    return _repository.updateCurrentProfile(input);
  }
}

import 'package:app/core/result/result.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';

class LoadProfileUseCase {
  LoadProfileUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Result<FabricatorProfile>> call({String? userId}) {
    return _repository.loadProfile(userId: userId);
  }
}

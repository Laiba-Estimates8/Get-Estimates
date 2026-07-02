import 'package:app/core/result/result.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';

class WatchProfileUseCase {
  WatchProfileUseCase(this._repository);

  final ProfileRepository _repository;

  Stream<Result<FabricatorProfile>> call({String? userId}) {
    return _repository.watchProfile(userId: userId);
  }
}

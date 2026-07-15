import 'package:app/core/result/result.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/update_fabricator_profile_input.dart';

abstract class ProfileRepository {
  Future<Result<FabricatorProfile>> loadProfile({String? userId});

  Future<Result<FabricatorProfile>> loadPublicProfileBySlug(String slug);

  Stream<Result<FabricatorProfile>> watchProfile({String? userId});

  Future<Result<void>> updateCurrentProfile(UpdateFabricatorProfileInput input);

  Future<Result<void>> updateCurrentProfilePhoto(String localPath);

  Future<Result<void>> removeCurrentProfilePhoto();

  Future<Result<void>> signOut();

  Future<Result<void>> requestCurrentAccountDeletion();
}

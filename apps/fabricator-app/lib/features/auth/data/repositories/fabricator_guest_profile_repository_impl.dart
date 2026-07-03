import 'package:app/features/auth/data/datasources/fabricator_guest_profile_remote_datasource.dart';
import 'package:app/features/auth/domain/entities/fabricator_guest_profile_input.dart';
import 'package:app/features/auth/domain/repositories/fabricator_guest_profile_repository.dart';

class FabricatorGuestProfileRepositoryImpl
    implements FabricatorGuestProfileRepository {
  FabricatorGuestProfileRepositoryImpl(this._remoteDataSource);

  final FabricatorGuestProfileRemoteDataSource _remoteDataSource;

  @override
  Future<void> completeGuestProfile(FabricatorGuestProfileInput input) {
    return _remoteDataSource.completeGuestProfile(
      fullName: input.fullName,
      city: input.city,
      phoneNumber: input.phoneNumber,
    );
  }
}

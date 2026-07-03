import 'package:app/features/auth/domain/entities/fabricator_guest_profile_input.dart';
import 'package:app/features/auth/domain/repositories/fabricator_guest_profile_repository.dart';

class CompleteGuestFabricatorProfileUseCase {
  CompleteGuestFabricatorProfileUseCase(this._repository);

  final FabricatorGuestProfileRepository _repository;

  Future<void> call(FabricatorGuestProfileInput input) {
    return _repository.completeGuestProfile(input);
  }
}

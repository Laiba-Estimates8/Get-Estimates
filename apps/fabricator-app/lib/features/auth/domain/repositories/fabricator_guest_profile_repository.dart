import 'package:app/features/auth/domain/entities/fabricator_guest_profile_input.dart';

abstract class FabricatorGuestProfileRepository {
  Future<void> completeGuestProfile(FabricatorGuestProfileInput input);
}

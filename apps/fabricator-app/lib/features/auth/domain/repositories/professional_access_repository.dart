import 'package:app/features/auth/domain/entities/professional_access.dart';

abstract class ProfessionalAccessRepository {
  Future<ProfessionalAccessSnapshot> loadAccess({
    required ProfessionalRole role,
    bool forceRefresh = false,
  });

  Future<void> completeIdentity({
    required ProfessionalRole role,
    required String fullName,
    required String city,
  });

  Future<void> clearActiveSession();
}

import 'package:app/features/auth/domain/entities/professional_access.dart';

abstract class DesignerAccessRepository {
  Future<ProfessionalAccessSnapshot> loadAccess({bool forceRefresh = false});

  Future<void> completeIdentity({
    required String fullName,
    required String city,
  });
}

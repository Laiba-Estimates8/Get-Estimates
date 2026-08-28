import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/repositories/professional_access_repository.dart';

class CompleteProfessionalIdentityUseCase {
  const CompleteProfessionalIdentityUseCase(this._repository);

  final ProfessionalAccessRepository _repository;

  Future<void> call({
    required ProfessionalRole role,
    required String fullName,
    required String city,
  }) {
    final name = fullName.trim();
    final location = city.trim();
    if (name.isEmpty || location.isEmpty) {
      throw ArgumentError('Name and city are required.');
    }
    return _repository.completeIdentity(
      role: role,
      fullName: name,
      city: location,
    );
  }
}

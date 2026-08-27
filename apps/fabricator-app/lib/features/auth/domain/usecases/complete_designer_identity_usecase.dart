import 'package:app/features/auth/domain/repositories/designer_access_repository.dart';

class CompleteDesignerIdentityUseCase {
  const CompleteDesignerIdentityUseCase(this._repository);

  final DesignerAccessRepository _repository;

  Future<void> call({required String fullName, required String city}) {
    final normalizedName = fullName.trim();
    final normalizedCity = city.trim();
    if (normalizedName.isEmpty || normalizedCity.isEmpty) {
      throw ArgumentError('Name and city are required.');
    }
    return _repository.completeIdentity(
      fullName: normalizedName,
      city: normalizedCity,
    );
  }
}

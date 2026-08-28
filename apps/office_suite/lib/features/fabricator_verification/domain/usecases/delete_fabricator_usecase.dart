import '../repositories/fabricator_verification_repository.dart';

class DeleteFabricatorUseCase {
  const DeleteFabricatorUseCase(this._repository);

  final FabricatorVerificationRepository _repository;

  Future<void> call(String uid) => _repository.deleteFabricator(uid);
}

import '../entities/fabricator_verification_record.dart';
import '../repositories/fabricator_verification_repository.dart';

class GetFabricatorVerificationDetailUseCase {
  const GetFabricatorVerificationDetailUseCase(this._repository);

  final FabricatorVerificationRepository _repository;

  Future<FabricatorVerificationRecord?> call(String uid) {
    return _repository.getFabricatorVerificationDetail(uid);
  }
}

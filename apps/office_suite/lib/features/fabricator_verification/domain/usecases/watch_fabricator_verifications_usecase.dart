import '../entities/fabricator_verification_record.dart';
import '../repositories/fabricator_verification_repository.dart';

class WatchFabricatorVerificationsUseCase {
  const WatchFabricatorVerificationsUseCase(this._repository);

  final FabricatorVerificationRepository _repository;

  Stream<List<FabricatorVerificationRecord>> call() {
    return _repository.watchFabricatorVerifications();
  }
}

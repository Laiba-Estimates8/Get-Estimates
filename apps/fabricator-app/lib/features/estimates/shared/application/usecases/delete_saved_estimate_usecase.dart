import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';

class DeleteSavedEstimateUseCase {
  const DeleteSavedEstimateUseCase(this._repository);

  final SavedEstimatesRepository _repository;

  Future<bool> call(String designId) {
    return _repository.deleteEstimateByDesignId(designId);
  }
}

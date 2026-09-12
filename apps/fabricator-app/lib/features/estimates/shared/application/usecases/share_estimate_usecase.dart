import '../../domain/repositories/estimate_export_repository.dart';

class ShareEstimateUseCase {
  const ShareEstimateUseCase(this._repository);
  final EstimateExportRepository _repository;

  Future<void> call({
    required String title,
    required Map<String, String> rows,
  }) {
    return _repository.share(title: title, rows: rows);
  }
}

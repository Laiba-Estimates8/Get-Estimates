abstract interface class EstimateExportRepository {
  Future<void> share({
    required String title,
    required Map<String, String> rows,
  });
}

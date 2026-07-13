class EstimateDraft {
  const EstimateDraft({
    required this.draftId,
    required this.flowType,
    required this.draftKey,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    this.linkedEstimateLocalId,
  });

  final String draftId;
  final String flowType;
  final String draftKey;
  final String? linkedEstimateLocalId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final DateTime updatedAt;
}

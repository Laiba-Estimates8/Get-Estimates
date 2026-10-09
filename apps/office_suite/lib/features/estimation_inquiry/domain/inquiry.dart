class EstimationInquiry {
  const EstimationInquiry({
    required this.stage,
    required this.service,
    required this.preferredTime,
    required this.appInstalled,
    required this.conversationId,
    required this.assignedTo,
    required this.providerAssignee,
    required this.photos,
    this.visitAt,
  });
  final String stage,
      service,
      preferredTime,
      appInstalled,
      conversationId,
      assignedTo,
      providerAssignee;
  final List<String> photos;
  final DateTime? visitAt;
  static const stages = [
    'New Lead',
    'Contacted',
    'Visit Pending',
    'Visit Scheduled',
    'Visit Completed',
    'Estimate Sent',
  ];
}

abstract class InquiryRepository {
  Stream<EstimationInquiry?> watch(String id);
  Future<void> update(String id, String stage, DateTime? visitAt);
}

class UpdateInquiry {
  const UpdateInquiry(this.repository);
  final InquiryRepository repository;
  Future<void> call(String id, String stage, DateTime? visitAt) =>
      repository.update(id, stage, visitAt);
}

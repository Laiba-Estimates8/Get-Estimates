enum FabricatorShellProjectSource { submittedBid, savedProject }

class FabricatorShellProject {
  const FabricatorShellProject({
    required this.projectId,
    required this.title,
    required this.status,
    required this.location,
    required this.windowsText,
    required this.budgetText,
    required this.estimatesText,
    required this.dateText,
    required this.customerBudgetPkr,
    required this.source,
    this.customerName,
    this.sizeText = '—',
    this.tags = const <String>[],
    this.postedAgoText,
    this.vendorId = '',
    this.submittedAt,
  });

  final String projectId;
  final String title;
  final String status;
  final String location;
  final String windowsText;
  final String budgetText;
  final String estimatesText;
  final String dateText;
  final String? customerName;
  final String sizeText;
  final List<String> tags;
  final String? postedAgoText;
  final int customerBudgetPkr;
  final String vendorId;
  final DateTime? submittedAt;
  final FabricatorShellProjectSource source;

  bool get isSavedProject =>
      source == FabricatorShellProjectSource.savedProject;
}

class FabricatorShellProjectsSnapshot {
  const FabricatorShellProjectsSnapshot({
    this.currentUserId = '',
    this.projects = const <FabricatorShellProject>[],
  });

  final String currentUserId;
  final List<FabricatorShellProject> projects;
}

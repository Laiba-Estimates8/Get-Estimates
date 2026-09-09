class ArchitectInquiry {
  const ArchitectInquiry({
    required this.id,
    required this.homeownerName,
    required this.projectTitle,
    required this.projectType,
    required this.location,
    required this.status,
    required this.description,
    required this.homeownerUid,
    required this.architectUid,
    this.architectUnread = false,
    this.areaSqFt,
    this.createdAt,
    this.lastMessageAt,
  });
  final String id,
      homeownerName,
      projectTitle,
      projectType,
      location,
      status,
      description,
      homeownerUid,
      architectUid;
  final bool architectUnread;
  final int? areaSqFt;
  final DateTime? createdAt, lastMessageAt;
}

abstract interface class DesignerInquiriesRepository {
  Stream<List<ArchitectInquiry>> watchCurrentInquiries();
}

class WatchDesignerInquiries {
  const WatchDesignerInquiries(this.repository);
  final DesignerInquiriesRepository repository;
  Stream<List<ArchitectInquiry>> call() => repository.watchCurrentInquiries();
}

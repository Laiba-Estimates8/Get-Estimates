import 'package:cloud_firestore/cloud_firestore.dart';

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

  final String id;
  final String homeownerName;
  final String projectTitle;
  final String projectType;
  final String location;
  final String status;
  final String description;
  final String homeownerUid;
  final String architectUid;
  final bool architectUnread;
  final int? areaSqFt;
  final DateTime? createdAt;
  final DateTime? lastMessageAt;

  factory ArchitectInquiry.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final timestamp = data['createdAt'];
    final lastMessageTimestamp = data['lastMessageAt'];
    return ArchitectInquiry(
      id: snapshot.id,
      homeownerName:
          (data['homeownerName'] as String?)?.trim().isNotEmpty == true
          ? data['homeownerName'] as String
          : 'Homeowner',
      projectTitle: (data['projectTitle'] as String?)?.trim().isNotEmpty == true
          ? data['projectTitle'] as String
          : 'New project inquiry',
      projectType: data['projectType'] as String? ?? 'Architecture',
      location: data['location'] as String? ?? '',
      status: data['status'] as String? ?? 'new',
      description: data['description'] as String? ?? '',
      homeownerUid: data['homeownerUid'] as String? ?? '',
      architectUid: data['architectUid'] as String? ?? '',
      architectUnread: data['architectUnread'] == true,
      areaSqFt: (data['areaSqFt'] as num?)?.toInt(),
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
      lastMessageAt: lastMessageTimestamp is Timestamp
          ? lastMessageTimestamp.toDate()
          : null,
    );
  }
}

class ArchitectInquiryRepository {
  ArchitectInquiryRepository._();

  static final instance = ArchitectInquiryRepository._();

  Stream<DateTime?> watchHomeownerReadAt(String inquiryId) => FirebaseFirestore
      .instance
      .collection('architect_inquiries')
      .doc(inquiryId)
      .snapshots()
      .map((snapshot) {
        final value = snapshot.data()?['homeownerLastReadAt'];
        return value is Timestamp ? value.toDate() : null;
      });

  Stream<List<ArchitectInquiry>> watchArchitectInquiries(String uid) {
    if (uid.trim().isEmpty) return Stream.value(const []);
    return FirebaseFirestore.instance
        .collection('architect_inquiries')
        .where('architectUid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final inquiries = snapshot.docs
              .map(ArchitectInquiry.fromSnapshot)
              .toList();
          inquiries.sort((a, b) {
            final left =
                a.lastMessageAt ??
                a.createdAt ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final right =
                b.lastMessageAt ??
                b.createdAt ??
                DateTime.fromMillisecondsSinceEpoch(0);
            return right.compareTo(left);
          });
          return inquiries;
        });
  }

  Future<void> updateStatus({
    required String inquiryId,
    required String status,
  }) {
    return FirebaseFirestore.instance
        .collection('architect_inquiries')
        .doc(inquiryId)
        .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
  }
}

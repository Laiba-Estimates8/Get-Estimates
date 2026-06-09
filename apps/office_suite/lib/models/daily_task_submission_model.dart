import 'package:cloud_firestore/cloud_firestore.dart';

class DailyTaskAttachment {
  const DailyTaskAttachment({
    required this.name,
    required this.url,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String name;
  final String url;
  final String mimeType;
  final int sizeBytes;

  factory DailyTaskAttachment.fromMap(Map<String, dynamic> data) {
    return DailyTaskAttachment(
      name: (data['name'] ?? '').toString(),
      url: (data['url'] ?? '').toString(),
      mimeType: (data['mimeType'] ?? 'application/octet-stream').toString(),
      sizeBytes: (data['sizeBytes'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'url': url,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
      };
}

class DailyTaskSubmissionModel {
  const DailyTaskSubmissionModel({
    required this.id,
    required this.userId,
    required this.employeeName,
    required this.employeeId,
    required this.role,
    required this.summary,
    required this.createdAt,
    required this.attachments,
  });

  final String id;
  final String userId;
  final String employeeName;
  final String employeeId;
  final String role;
  final String summary;
  final DateTime createdAt;
  final List<DailyTaskAttachment> attachments;

  factory DailyTaskSubmissionModel.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return DailyTaskSubmissionModel(
      id: doc.id,
      userId: (data['userId'] ?? '').toString(),
      employeeName: (data['employeeName'] ?? '').toString(),
      employeeId: (data['employeeId'] ?? '').toString(),
      role: (data['role'] ?? '').toString(),
      summary: (data['summary'] ?? '').toString(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      attachments: (data['attachments'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DailyTaskAttachment.fromMap)
          .toList(),
    );
  }
}

import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/daily_task_submission_model.dart';
import 'package:office_suite/services/storage_service.dart';
import 'package:office_suite/services/user_management_service.dart';

class PendingDailyTaskFile {
  const PendingDailyTaskFile({
    required this.name,
    required this.bytes,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String name;
  final Uint8List bytes;
  final String mimeType;
  final int sizeBytes;
}

class DailyTasksService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final StorageService _storage = StorageService();

  Stream<List<DailyTaskSubmissionModel>> streamAllSubmissions() {
    return _db.collection('daily_tasks').snapshots().map((snap) {
      final list = snap.docs
          .map(DailyTaskSubmissionModel.fromFirestore)
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<DailyTaskSubmissionModel>> streamMySubmissions(String userId) {
    return _db
        .collection('daily_tasks')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map(DailyTaskSubmissionModel.fromFirestore)
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Future<void> submitDailyTask({
    required String userId,
    required String employeeName,
    required String employeeId,
    required String role,
    required String summary,
    required List<PendingDailyTaskFile> files,
  }) async {
    final cleanSummary = summary.trim();
    if (cleanSummary.isEmpty) {
      throw 'Please add a brief task summary.';
    }

    final docRef = _db.collection('daily_tasks').doc();
    final attachments = <DailyTaskAttachment>[];
    for (final file in files) {
      final url = await _storage.uploadDailyTaskAttachment(
        userId: userId,
        submissionId: docRef.id,
        fileName: file.name,
        bytes: file.bytes,
        mimeType: file.mimeType,
      );
      attachments.add(
        DailyTaskAttachment(
          name: file.name,
          url: url,
          mimeType: file.mimeType,
          sizeBytes: file.sizeBytes,
        ),
      );
    }

    await docRef.set({
      'userId': userId,
      'employeeName': employeeName,
      'employeeId': employeeId,
      'role': canonicalRole(role),
      'summary': cleanSummary,
      'attachments': attachments.map((e) => e.toMap()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

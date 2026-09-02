import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/task_model.dart';

class TasksService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _col = 'tasks';

  // ── Streams ──────────────────────────────────────────────────────────────

  Stream<QuerySnapshot> getTasksStream({String? assignedTo}) {
    if (assignedTo != null && assignedTo.isNotEmpty) {
      return _db
          .collection(_col)
          .where('assignedTo', isEqualTo: assignedTo)
          .snapshots();
    }
    return _db.collection(_col).snapshots();
  }

  Stream<QuerySnapshot> getTasksByStatusStream(
    String status, {
    String? assignedTo,
  }) => assignedTo != null
      ? _db
            .collection(_col)
            .where('assignedTo', isEqualTo: assignedTo)
            .where('status', isEqualTo: status)
            .snapshots()
      : _db.collection(_col).where('status', isEqualTo: status).snapshots();

  // ── Futures ───────────────────────────────────────────────────────────────

  Future<List<TaskModel>> getTasks({String? assignedTo}) async {
    Query q = _db.collection(_col);
    if (assignedTo != null && assignedTo.isNotEmpty) {
      q = q.where('assignedTo', isEqualTo: assignedTo);
    }
    final snap = await q.get();
    return snap.docs.map(TaskModel.fromFirestore).toList();
  }

  Future<TaskModel?> getTask(String id) async {
    final doc = await _db.collection(_col).doc(id).get();
    return doc.exists ? TaskModel.fromFirestore(doc) : null;
  }

  Future<String> createTask(TaskModel task) async {
    final ref = await _db.collection(_col).add(task.toFirestore());
    return ref.id;
  }

  Future<void> updateTask(String id, Map<String, dynamic> data) =>
      _db.collection(_col).doc(id).update(data);

  /// Updates only the editable fields captured by the FSE site-visit form.
  /// Review, assignment history, completion, and status fields are preserved.
  Future<void> updateSiteVisit(TaskModel task) => updateTask(task.id, {
    'leadId': task.leadId,
    'assignedToUserId': task.assignedToUserId,
    'geoVerified': task.siteLatitude != null && task.siteLongitude != null,
    'clientName': task.clientName,
    'clientPhone': task.clientPhone,
    'clientWhatsapp': task.clientWhatsapp,
    'plotSize': task.plotSize,
    'siteAddress': task.siteAddress,
    'siteLatitude': task.siteLatitude,
    'siteLongitude': task.siteLongitude,
    'siteLocationAccuracy': task.siteLocationAccuracy,
    'constructionStage': task.constructionStage,
    'needsAnotherVisit': task.needsAnotherVisit,
    'nextVisitDate': task.nextVisitDate == null
        ? null
        : Timestamp.fromDate(task.nextVisitDate!),
    'appInstalled': task.appInstalled,
    'meetingPerson': task.meetingPerson,
    'availabilityDate': task.availabilityDate == null
        ? null
        : Timestamp.fromDate(task.availabilityDate!),
    'notes': task.notes,
  });

  Future<void> assignTask(
    String id,
    String userId, {
    String? assignedById,
    String? assignedByName,
    String? assignedByRole,
  }) => updateTask(id, {
    'assignedTo': userId,
    'status': TaskStatus.pending,
    'assignedById': assignedById,
    'assignedByName': assignedByName,
    'assignedByRole': assignedByRole,
    'assignedAt': Timestamp.now(),
  });

  Future<void> updateStatus(String id, String status) =>
      updateTask(id, {'status': status});

  Future<void> completeTask(String id) =>
      updateTask(id, {'status': TaskStatus.completed});

  Future<void> verifyGeo(String id) => updateTask(id, {'geoVerified': true});

  Future<void> reviewSiteVisit({
    required String taskId,
    required String status,
    required String reviewerId,
    required String reviewerName,
    String? remarks,
  }) async {
    final batch = _db.batch();
    final taskRef = _db.collection(_col).doc(taskId);
    final reviewRef = taskRef.collection('reviews').doc();
    final now = Timestamp.now();
    batch.set(reviewRef, {
      'taskId': taskId,
      'status': status,
      'reviewerId': reviewerId,
      'reviewerName': reviewerName,
      'reviewerRole': 'MAG',
      'reviewedAt': now,
      'remarks': remarks?.trim(),
    });
    batch.update(taskRef, {
      'status': status,
      'reviewedById': reviewerId,
      'reviewedByName': reviewerName,
      'reviewedAt': now,
      'reviewRemarks': remarks?.trim(),
    });
    await batch.commit();
  }

  Future<void> recordSiteVisitContactAttempt({
    required String taskId,
    required String channel,
    required String actorId,
    required String actorName,
    required bool launched,
  }) => _db.collection(_col).doc(taskId).collection('reviews').add({
    'taskId': taskId,
    'eventType': 'contact_attempt',
    'status': 'Contacted',
    'channel': channel,
    'launched': launched,
    'reviewerId': actorId,
    'reviewerName': actorName,
    'reviewerRole': 'MAG',
    'reviewedAt': Timestamp.now(),
  });

  Future<void> submitFseFeedback({
    required String taskId,
    required int rating,
    required String feedback,
    required String reviewerId,
    required String reviewerName,
  }) => _db.collection(_col).doc(taskId).collection('reviews').add({
    'taskId': taskId,
    'eventType': 'fse_feedback',
    'status': 'FSE Feedback',
    'rating': rating,
    'remarks': feedback.trim(),
    'reviewerId': reviewerId,
    'reviewerName': reviewerName,
    'reviewerRole': 'MAG',
    'reviewedAt': Timestamp.now(),
  });

  Future<void> updateAttachment(String id, String url) =>
      updateTask(id, {'attachmentUrl': url});

  /// Saves the full FSE task completion form data and marks task as completed.
  Future<void> submitTaskCompletion({
    required String taskId,
    required String constructionStage,
    required bool guardGift,
    required bool ownerGift,
    required bool meetingWithOwner,
    required bool windowsRequired,
    String? windowsType,
    required bool gatesRequired,
    required bool panelsRequired,
    DateTime? reminderDate,
    String? notes,
    List<String> attachmentUrls = const [],
    String? quotationUrl,
  }) => updateTask(taskId, {
    'status': TaskStatus.completed,
    'completionSubmitted': true,
    'constructionStage': constructionStage,
    'guardGift': guardGift,
    'ownerGift': ownerGift,
    'meetingWithOwner': meetingWithOwner,
    'windowsRequired': windowsRequired,
    'windowsType': windowsType,
    'gatesRequired': gatesRequired,
    'panelsRequired': panelsRequired,
    'reminderDate': reminderDate != null
        ? Timestamp.fromDate(reminderDate)
        : null,
    'notes': notes,
    'attachmentUrls': attachmentUrls,
    'quotationUrl': quotationUrl,
  });

  /// Creates a vetting task originating from CX department.
  Future<String> createVettingTask({
    required String createdById,
    required String clientName,
    required String clientPhone,
    required String siteAddress,
    required DateTime availabilityDate,
    required String availabilityFrom,
    required String availabilityTill,
    required double vettingCharges,
    String? notes,
  }) {
    final task = TaskModel(
      id: '',
      leadId: '',
      assignedTo: '',
      taskType: TaskType.vetting,
      status: TaskStatus.pending,
      createdAt: DateTime.now(),
      createdByRole: 'CX',
      createdById: createdById,
      clientName: clientName,
      clientPhone: clientPhone,
      siteAddress: siteAddress,
      availabilityDate: availabilityDate,
      availabilityFrom: availabilityFrom,
      availabilityTill: availabilityTill,
      vettingCharges: vettingCharges,
      vettingNote: notes,
    );
    return createTask(task);
  }

  Future<void> deleteTask(String id) => _db.collection(_col).doc(id).delete();
}

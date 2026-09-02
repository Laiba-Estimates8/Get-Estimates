import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:office_suite/models/ticket_model.dart';

/// Customer support queues — backed by **`support_threads`** (same as homeowner
/// live chat and admin-panel Chat Support).
class TicketsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  static const String _collection = 'support_threads';

  Stream<QuerySnapshot<Map<String, dynamic>>> getTicketsStream() {
    return _firestore
        .collection(_collection)
        .orderBy('updatedAt', descending: true)
        .limit(120)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getThreadStream(String id) =>
      _firestore.collection(_collection).doc(id).snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessagesStream(String id) =>
      _firestore
          .collection(_collection)
          .doc(id)
          .collection('messages')
          .orderBy('createdAt', descending: false)
          .limit(120)
          .snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> getInternalNotesStream(
    String id,
  ) => _firestore
      .collection(_collection)
      .doc(id)
      .collection('internal_notes')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> getApprovedTemplatesStream() =>
      _firestore
          .collection('support_message_templates')
          .where('status', isEqualTo: 'approved')
          .limit(100)
          .snapshots();

  Future<List<TicketModel>> getTickets() async {
    final snapshot = await _firestore
        .collection(_collection)
        .orderBy('updatedAt', descending: true)
        .limit(120)
        .get();
    return snapshot.docs.map(TicketModel.fromFirestore).toList();
  }

  /// CX / desk-only thread (participant = opener).
  Future<String> createDeskTicket({required String subject}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Must be signed in to create a ticket.');
    }
    final ref = await _firestore.collection(_collection).add({
      'subject': subject.trim(),
      'threadType': 'cx_desk',
      'participants': [uid],
      'openedByDeskUid': uid,
      'status': 'open',
      'lastMessage': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Back-compat shim used by CX dashboard FAB.
  Future<String> createTicket(TicketModel ticket) async =>
      createDeskTicket(subject: ticket.subject);

  Future<void> setThreadStatus(String id, String statusKey) async {
    final key = TicketModel.normalizeStatusKey(statusKey).trim().toLowerCase();
    await _firestore.collection(_collection).doc(id).update({
      'status': key,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> assignToCurrentUser(String id) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Must be signed in.');
    await _firestore.collection(_collection).doc(id).update({
      'assignedTo': user.uid,
      'assignedToName': user.displayName ?? user.email ?? 'Support agent',
      'assignedAt': FieldValue.serverTimestamp(),
      'handlingMode': 'human',
      'botReplyEnabled': false,
      'aiReplyEnabled': false,
      'firstResponseAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> releaseToAi(String id) async {
    await _firestore.collection(_collection).doc(id).update({
      'handlingMode': 'ai',
      'botReplyEnabled': true,
      'aiReplyEnabled': true,
      'assignedTo': FieldValue.delete(),
      'assignedToName': FieldValue.delete(),
      'releasedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markRead(String id) async {
    await _firestore.collection(_collection).doc(id).update({
      'unreadCount': 0,
      'lastReadAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addLabel(String id, String label) async {
    final normalized = label.trim().toLowerCase();
    if (normalized.isEmpty) return;
    await _firestore.collection(_collection).doc(id).update({
      'labels': FieldValue.arrayUnion([normalized]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeLabel(String id, String label) async {
    await _firestore.collection(_collection).doc(id).update({
      'labels': FieldValue.arrayRemove([label]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setFollowUp(String id, DateTime? dueAt) async {
    await _firestore.collection(_collection).doc(id).update({
      'followUpAt': dueAt == null
          ? FieldValue.delete()
          : Timestamp.fromDate(dueAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addInternalNote({
    required String threadId,
    required String text,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final trimmed = text.trim();
    if (user == null) throw StateError('Must be signed in.');
    if (trimmed.isEmpty) return;
    await _firestore
        .collection(_collection)
        .doc(threadId)
        .collection('internal_notes')
        .add({
          'text': trimmed,
          'authorUid': user.uid,
          'authorName': user.displayName ?? user.email ?? 'Support agent',
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  Future<Map<String, dynamic>> sendWhatsAppMessage({
    required String threadId,
    required String text,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Must be signed in.');
    final random = Random.secure().nextInt(1 << 32).toRadixString(16);
    final operationId =
        'office_${DateTime.now().microsecondsSinceEpoch}_$random';
    final callable = _functions.httpsCallable('sendWhatChimpSupportMessage');
    final result = await callable.call<Map<String, dynamic>>({
      'threadId': threadId,
      'text': text.trim(),
      'clientOperationId': operationId,
    });
    return Map<String, dynamic>.from(result.data);
  }

  Future<Map<String, dynamic>> sendWhatsAppTemplate({
    required String threadId,
    required String templateName,
    String languageCode = 'en',
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Must be signed in.');
    final random = Random.secure().nextInt(1 << 32).toRadixString(16);
    final operationId =
        'office_template_${DateTime.now().microsecondsSinceEpoch}_$random';
    final callable = _functions.httpsCallable('sendSupportWhatsAppMessage');
    final result = await callable.call<Map<String, dynamic>>({
      'threadId': threadId,
      'template': {'name': templateName, 'languageCode': languageCode},
      'clientOperationId': operationId,
    });
    return Map<String, dynamic>.from(result.data);
  }

  /// Back-compat: merge map was `{'status': 'Open'}`
  Future<void> updateTicket(String id, Map<String, dynamic> data) async {
    final patch = Map<String, dynamic>.from(data);
    if (patch.containsKey('status')) {
      await setThreadStatus(id, patch['status'].toString());
    }
    patch.remove('status');
    if (patch.isEmpty) return;
    patch['updatedAt'] = FieldValue.serverTimestamp();
    await _firestore.collection(_collection).doc(id).update(patch);
  }

  Future<void> sendSupportMessage({
    required String threadId,
    required String text,
    String? senderUid,
  }) async {
    final uid = senderUid ?? FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      throw StateError('Must be signed in.');
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final threadRef = _firestore.collection(_collection).doc(threadId);
    final msgRef = threadRef.collection('messages').doc();
    final batch = _firestore.batch();
    batch.set(msgRef, {
      'senderId': uid,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final short = trimmed.length > 200
        ? '${trimmed.substring(0, 200)}…'
        : trimmed;
    batch.set(threadRef, {
      'lastMessage': short,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  /// Deprecated: embedded `messages[]` on `tickets/` — use [sendSupportMessage].
  Future<void> addMessage(String id, Map<String, dynamic> message) async {
    final text =
        message['text']?.toString() ?? message['Text']?.toString() ?? '';
    await sendSupportMessage(threadId: id, text: text);
  }
}

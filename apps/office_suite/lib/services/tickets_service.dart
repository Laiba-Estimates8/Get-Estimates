import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:office_suite/models/ticket_model.dart';

/// Customer support queues — backed by **`support_threads`** (same as homeowner
/// live chat and admin-panel Chat Support).
class TicketsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'support_threads';

  Stream<QuerySnapshot<Map<String, dynamic>>> getTicketsStream() {
    return _firestore
        .collection(_collection)
        .orderBy('updatedAt', descending: true)
        .limit(120)
        .snapshots();
  }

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
    final key =
        TicketModel.normalizeStatusKey(statusKey).trim().toLowerCase();
    await _firestore.collection(_collection).doc(id).update({
      'status': key,
      'updatedAt': FieldValue.serverTimestamp(),
    });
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
    final short = trimmed.length > 200 ? '${trimmed.substring(0, 200)}…' : trimmed;
    batch.set(
      threadRef,
      {
        'lastMessage': short,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  /// Deprecated: embedded `messages[]` on `tickets/` — use [sendSupportMessage].
  Future<void> addMessage(String id, Map<String, dynamic> message) async {
    final text =
        message['text']?.toString() ?? message['Text']?.toString() ?? '';
    await sendSupportMessage(threadId: id, text: text);
  }
}

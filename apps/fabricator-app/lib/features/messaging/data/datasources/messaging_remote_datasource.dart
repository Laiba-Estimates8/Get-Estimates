import 'package:app/features/messaging/data/models/support_chat_message_remote_model.dart';
import 'package:app/features/messaging/data/models/support_thread_remote_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MessagingRemoteDataSource {
  MessagingRemoteDataSource(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String? currentUserId() => _auth.currentUser?.uid;

  String supportThreadIdForUser(String uid) => 'fabricator_support_$uid';

  Stream<Map<String, dynamic>?> watchCurrentUserData(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map(
      (snapshot) => snapshot.data(),
    );
  }

  Stream<SupportThreadRemoteModel> watchSupportThreadSummary(String uid) {
    final threadId = supportThreadIdForUser(uid);
    return _firestore.collection('support_threads').doc(threadId).snapshots().map(
      (snapshot) {
        final data = snapshot.data() ?? const <String, dynamic>{};
        return SupportThreadRemoteModel(
          threadId: threadId,
          lastMessage: (data['lastMessage'] ?? '').toString(),
          updatedAt: _toDateTime(data['updatedAt']),
        );
      },
    );
  }

  Stream<List<SupportChatMessageRemoteModel>> watchSupportMessages(String uid) {
    final threadId = supportThreadIdForUser(uid);
    return _firestore
        .collection('support_threads')
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => SupportChatMessageRemoteModel(
                  id: doc.id,
                  senderId: (doc.data()['senderId'] ?? '').toString(),
                  text: (doc.data()['text'] ?? '').toString(),
                  createdAt: _toDateTime(doc.data()['createdAt']),
                ),
              )
              .toList(growable: false),
        );
  }

  Future<void> ensureSupportThread(String uid) async {
    final id = supportThreadIdForUser(uid);
    final ref = _firestore.collection('support_threads').doc(id);
    await ref.set({
      'threadType': 'fabricator_support',
      'participants': [uid],
      'fabricatorId': uid,
      'requesterRole': 'fabricator',
      'status': 'open',
      'lastMessage': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> sendSupportMessage({
    required String uid,
    required String text,
  }) async {
    final threadId = supportThreadIdForUser(uid);
    final threadRef = _firestore.collection('support_threads').doc(threadId);
    final msgRef = threadRef.collection('messages').doc();
    final batch = _firestore.batch();
    batch.set(msgRef, {
      'senderId': uid,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(threadRef, {
      'threadType': 'fabricator_support',
      'participants': [uid],
      'fabricatorId': uid,
      'lastMessage': text.length > 200 ? '${text.substring(0, 200)}…' : text,
      'updatedAt': FieldValue.serverTimestamp(),
      'requesterRole': 'fabricator',
      'status': 'open',
    }, SetOptions(merge: true));
    await batch.commit();
  }

  DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }
}

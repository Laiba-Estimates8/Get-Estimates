import 'package:cloud_firestore/cloud_firestore.dart';

/// Kept compatible with the existing support queue consumers.
String fabricatorSupportThreadDocId(String uid) => 'homeowner_support_$uid';

Future<void> fabricatorEnsureSupportThread(String uid) async {
  final id = fabricatorSupportThreadDocId(uid);
  final ref = FirebaseFirestore.instance.collection('support_threads').doc(id);
  await ref.set(
    {
      'threadType': 'homeowner_support',
      'participants': [uid],
      'homeownerId': uid,
      'fabricatorId': uid,
      'requesterRole': 'fabricator',
      'lastMessage': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    },
    SetOptions(merge: true),
  );
}

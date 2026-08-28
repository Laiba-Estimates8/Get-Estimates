import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fabricator_verification_record_model.dart';

class FabricatorVerificationRemoteDataSource {
  FabricatorVerificationRemoteDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<FabricatorVerificationRecordModel>>
  watchFabricatorVerifications() {
    return _firestore
        .collection('fabricators_verification')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final records = await Future.wait(
            snapshot.docs.map(
              (doc) =>
                  _composeRecord(uid: doc.id, verificationData: doc.data()),
            ),
          );
          return records;
        });
  }

  Future<FabricatorVerificationRecordModel?> getFabricatorVerificationDetail(
    String uid,
  ) async {
    final fabricatorDoc = await _firestore
        .collection('fabricators')
        .doc(uid)
        .get();
    final verificationDoc = await _firestore
        .collection('fabricators_verification')
        .doc(uid)
        .get();
    final userDoc = await _firestore.collection('users').doc(uid).get();

    if (!fabricatorDoc.exists && !verificationDoc.exists && !userDoc.exists) {
      return null;
    }

    return FabricatorVerificationRecordModel.fromDocuments(
      uid: uid,
      userData: userDoc.data() ?? const <String, dynamic>{},
      fabricatorData: fabricatorDoc.data() ?? const <String, dynamic>{},
      verificationData: verificationDoc.data() ?? const <String, dynamic>{},
    );
  }

  Future<void> approveFabricator({
    required String uid,
    required String reviewerUid,
    required String reviewerName,
    required String reviewerRole,
  }) async {
    await _writeDecision(
      uid: uid,
      reviewerUid: reviewerUid,
      reviewerName: reviewerName,
      reviewerRole: reviewerRole,
      verificationStatus: 'approved',
      accountStatus: 'approved',
    );
  }

  Future<void> rejectFabricator({
    required String uid,
    required String reviewerUid,
    required String reviewerName,
    required String reviewerRole,
    String? reason,
  }) async {
    await _writeDecision(
      uid: uid,
      reviewerUid: reviewerUid,
      reviewerName: reviewerName,
      reviewerRole: reviewerRole,
      verificationStatus: 'rejected',
      accountStatus: 'verification_pending',
      reason: reason,
    );
  }

  Future<void> deleteFabricator({required String uid}) async {
    final batch = _firestore.batch();
    batch.delete(_firestore.collection('fabricators_verification').doc(uid));
    batch.delete(_firestore.collection('fabricators').doc(uid));
    await batch.commit();
  }

  Future<void> _writeDecision({
    required String uid,
    required String reviewerUid,
    required String reviewerName,
    required String reviewerRole,
    required String verificationStatus,
    required String accountStatus,
    String? reason,
  }) async {
    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();

    batch.set(_firestore.collection('users').doc(uid), <String, dynamic>{
      'accountStatus': accountStatus,
      'verificationStatus': verificationStatus,
      'updatedAt': now,
    }, SetOptions(merge: true));

    batch.set(
      _firestore.collection('fabricators_verification').doc(uid),
      <String, dynamic>{
        'status': verificationStatus,
        'verificationStatus': verificationStatus,
        'reviewedAt': now,
        'reviewedByUid': reviewerUid,
        'reviewedByName': reviewerName,
        'reviewedByRole': reviewerRole,
        if (reason != null && reason.trim().isNotEmpty)
          'reviewReason': reason.trim(),
        'updatedAt': now,
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  Future<FabricatorVerificationRecordModel> _composeRecord({
    required String uid,
    required Map<String, dynamic> verificationData,
  }) async {
    final snapshots = await Future.wait([
      _firestore.collection('fabricators').doc(uid).get(),
      _firestore.collection('users').doc(uid).get(),
    ]);
    return FabricatorVerificationRecordModel.fromDocuments(
      uid: uid,
      userData: snapshots[1].data() ?? const <String, dynamic>{},
      fabricatorData: snapshots[0].data() ?? const <String, dynamic>{},
      verificationData: verificationData,
    );
  }
}

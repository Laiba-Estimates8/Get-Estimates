import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../professional_review/domain/review_account_status.dart';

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
            snapshot.docs
                .where((doc) => doc.data()['status'] != 'deleted')
                .map(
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
    await _firestore.runTransaction((transaction) async {
      final userRef = _firestore.collection('users').doc(uid);
      final user = await transaction.get(userRef);
      if (!user.exists) throw StateError('The account no longer exists.');
      final now = FieldValue.serverTimestamp();
      transaction.set(userRef, {
        'accountStatus': reviewAccountStatus(
          user.data()?['accountStatus'],
          'disabled',
        ),
        'updatedAt': now,
      }, SetOptions(merge: true));
      transaction
          .set(_firestore.collection('fabricators_verification').doc(uid), {
            'status': 'deleted',
            'verificationStatus': 'deleted',
            'deletedAt': now,
            'updatedAt': now,
          }, SetOptions(merge: true));
      transaction.set(_firestore.collection('fabricators').doc(uid), {
        'publicProfileEnabled': false,
        'updatedAt': now,
      }, SetOptions(merge: true));
    });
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
    await _firestore.runTransaction((batch) async {
      final userRef = _firestore.collection('users').doc(uid);
      final user = await batch.get(userRef);
      if (!user.exists) throw StateError('The account no longer exists.');

      batch.set(userRef, <String, dynamic>{
        'accountStatus': reviewAccountStatus(
          user.data()?['accountStatus'],
          accountStatus,
        ),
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
    });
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

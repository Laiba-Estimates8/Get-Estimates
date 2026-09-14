import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../features/professional_review/domain/review_account_status.dart';

class ArchitectReviewService {
  ArchitectReviewService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<void> review({
    required String uid,
    required String decision,
    required int expectedRevision,
    required String expectedStoragePath,
  }) async {
    final reviewer = _auth.currentUser;
    if (reviewer == null) throw StateError('Sign in before reviewing.');
    if (!['approved', 'rejected'].contains(decision)) {
      throw ArgumentError('Invalid verification decision.');
    }
    final verificationRef = _firestore
        .collection('architect_verification')
        .doc(uid);
    final notificationRef = _firestore.collection('notifications').doc();
    await _firestore
        .runTransaction((transaction) async {
          final snapshot = await transaction.get(verificationRef);
          final userRef = _firestore.collection('users').doc(uid);
          final user = await transaction.get(userRef);
          if (!user.exists) throw StateError('The account no longer exists.');
          final data = snapshot.data() ?? {};
          if (data['status'] != 'pending' ||
              ((data['submissionRevision'] as num?)?.toInt() ?? 0) !=
                  expectedRevision ||
              data['credentialStoragePath'] != expectedStoragePath) {
            throw StateError(
              'This submission changed or was reviewed. Refresh before reviewing.',
            );
          }
          final now = FieldValue.serverTimestamp();
          transaction.update(verificationRef, {
            'status': decision,
            'verificationStatus': decision,
            'accountStatus': decision == 'approved'
                ? 'approved'
                : 'verification_rejected',
            'reviewedAt': now,
            'reviewedByUid': reviewer.uid,
            'reviewedSubmissionRevision': expectedRevision,
            'reviewedCredentialStoragePath': expectedStoragePath,
            'updatedAt': now,
          });
          transaction.set(userRef, {
            'role': 'architect',
            'roles': FieldValue.arrayUnion(const ['architect']),
            'accountStatus': reviewAccountStatus(
              user.data()?['accountStatus'],
              decision == 'approved' ? 'approved' : 'verification_rejected',
            ),
            'verificationStatus': decision,
            'updatedAt': now,
          }, SetOptions(merge: true));
          transaction.set(notificationRef, {
            'targetUserId': uid,
            'recipientUid': uid,
            'type': 'architect_verification',
            'action': decision == 'approved'
                ? 'architect_approved'
                : 'architect_rejected',
            'title': decision == 'approved'
                ? 'Your Designer profile is approved'
                : 'Designer profile review update',
            'body': decision == 'approved'
                ? 'Complete your profile, add your portfolio, and start connecting with homeowners.'
                : 'Please correct your verification details and submit again.',
            'isRead': false,
            'read': false,
            'createdAt': now,
            'senderRole': 'office',
            'role': 'architect',
          });
        })
        .timeout(const Duration(seconds: 30));
  }
}

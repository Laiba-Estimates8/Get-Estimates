import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FabricatorGuestProfileRemoteDataSource {
  FabricatorGuestProfileRemoteDataSource({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<void> completeGuestProfile({
    required String fullName,
    required String city,
    required String phoneNumber,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Your session expired. Please verify your phone again.',
      );
    }

    final ref = _firestore.collection('users').doc(user.uid);
    final traceId = FabricatorLogger.traceId('auth-profile');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.info('firestore_query_start', {
      'feature': 'auth',
      'route': 'guest_profile_completion',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': user.uid,
      'traceId': traceId,
    });
    final snapshot = await ref.get();
    FabricatorLogger.info(
      snapshot.exists ? 'firestore_query_success' : 'firestore_query_empty',
      {
        'feature': 'auth',
        'route': 'guest_profile_completion',
        'collection': 'users',
        'documentPath': 'users/{uid}',
        'uid': user.uid,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      },
    );
    final existing = snapshot.data() ?? const <String, dynamic>{};
    final verificationDocument = await _firestore
        .collection('fabricators_verification')
        .doc(user.uid)
        .get();
    final accountStatus = (existing['accountStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final verificationStatus = (existing['verificationStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final isApproved =
        accountStatus == 'active' ||
        accountStatus == 'approved' ||
        verificationStatus == 'approved';
    final isPending =
        accountStatus == 'verification_pending' ||
        accountStatus == 'pending' ||
        verificationStatus == 'pending';
    final verificationDocStatus = (verificationDocument.data()?['status'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final hasPendingVerificationSubmission =
        verificationDocument.exists &&
        (verificationDocStatus == 'pending' ||
            verificationDocStatus == 'submitted' ||
            verificationDocStatus == 'under_review' ||
            verificationDocStatus == 'awaiting_approval');

    final payload = <String, dynamic>{
      'uid': user.uid,
      'fullName': fullName,
      'name': fullName,
      'city': city,
      'phoneNumber': phoneNumber,
      'phone': phoneNumber,
      'roles': mergeStoredRolesForWrite(
        existing,
        addRoles: const <String>['fabricator'],
      ),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final prevRole = (existing['role'] ?? '').toString().trim();
    if (prevRole.isEmpty) {
      payload['role'] = 'fabricator';
    }

    if (!isApproved && (!isPending || !hasPendingVerificationSubmission)) {
      payload['accountStatus'] = 'verification_required';
      payload['verificationStatus'] = 'not_submitted';
    }
    if (!snapshot.exists) {
      payload['role'] = 'fabricator';
      payload['createdAt'] = FieldValue.serverTimestamp();
    }

    final writeStopwatch = Stopwatch()..start();
    FabricatorLogger.info('firestore_write_start', {
      'feature': 'auth',
      'route': 'guest_profile_completion',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': user.uid,
      'traceId': traceId,
      'fields': payload.keys.toList(),
      'phone': phoneNumber,
    });
    try {
      await ref.set(payload, SetOptions(merge: true));
      FabricatorLogger.info('firestore_write_success', {
        'feature': 'auth',
        'route': 'guest_profile_completion',
        'collection': 'users',
        'documentPath': 'users/{uid}',
        'uid': user.uid,
        'durationMs': writeStopwatch.elapsedMilliseconds,
        'traceId': traceId,
      });
    } catch (error) {
      FabricatorLogger.error('firestore_write_error', {
        'feature': 'auth',
        'route': 'guest_profile_completion',
        'collection': 'users',
        'documentPath': 'users/{uid}',
        'uid': user.uid,
        'durationMs': writeStopwatch.elapsedMilliseconds,
        'traceId': traceId,
        'errorType': error.runtimeType,
      });
      rethrow;
    }

    try {
      await user.updateDisplayName(fullName);
    } catch (_) {}
  }
}

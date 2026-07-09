import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> mergeFabricatorUserDocAfterPhoneSignIn({
  required User user,
  required String phoneNumber,
  String? fullNameFromSignup,
  String? cityFromSignup,
}) async {
  final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
  final traceId = FabricatorLogger.traceId('auth-sync');
  final readStopwatch = Stopwatch()..start();
  FabricatorLogger.info('firestore_query_start', {
    'feature': 'auth',
    'route': 'phone_sign_in',
    'collection': 'users',
    'documentPath': 'users/{uid}',
    'uid': user.uid,
    'traceId': traceId,
  });
  final existing = await ref.get();
  final verificationDocument = await FirebaseFirestore.instance
      .collection('fabricators_verification')
      .doc(user.uid)
      .get();
  FabricatorLogger.info(
    existing.exists ? 'firestore_query_success' : 'firestore_query_empty',
    {
      'feature': 'auth',
      'route': 'phone_sign_in',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': user.uid,
      'durationMs': readStopwatch.elapsedMilliseconds,
      'traceId': traceId,
    },
  );

  var name = (fullNameFromSignup ?? '').trim();
  if (name.isEmpty) {
    name = (user.displayName ?? '').trim();
  }

  final payload = <String, dynamic>{
    'uid': user.uid,
    'phoneNumber': phoneNumber,
    'phone': phoneNumber,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  if (name.isNotEmpty) {
    payload['fullName'] = name;
    payload['name'] = name;
  }
  final city = (cityFromSignup ?? '').trim();
  if (city.isNotEmpty) {
    payload['city'] = city;
  }

  const desiredAccountStatus = 'verification_required';
  const desiredVerificationStatus = 'not_submitted';

  if (!existing.exists) {
    payload['createdAt'] = FieldValue.serverTimestamp();
    payload['role'] = 'fabricator';
    payload['roles'] = const <String>['fabricator'];
    payload['accountStatus'] = desiredAccountStatus;
    payload['verificationStatus'] = desiredVerificationStatus;
  } else {
    final prev = existing.data() ?? const <String, dynamic>{};
    payload['roles'] = mergeStoredRolesForWrite(
      prev,
      addRoles: const <String>['fabricator'],
    );
    final prevRole = (prev['role'] as String?)?.trim();
    if (prevRole == null || prevRole.isEmpty) {
      payload['role'] = 'fabricator';
    }
    final prevAccountStatus = (prev['accountStatus'] as String?)
        ?.trim()
        .toLowerCase();
    final prevVerificationStatus = (prev['verificationStatus'] as String?)
        ?.trim()
        .toLowerCase();
    final isApproved =
        prevAccountStatus == 'active' ||
        prevAccountStatus == 'approved' ||
        prevVerificationStatus == 'approved';
    final verificationDocStatus =
        (verificationDocument.data()?['status'] as String?)
            ?.trim()
            .toLowerCase() ??
        '';
    final hasPendingVerificationSubmission =
        verificationDocument.exists &&
        (verificationDocStatus == 'pending' ||
            verificationDocStatus == 'submitted' ||
            verificationDocStatus == 'under_review' ||
            verificationDocStatus == 'awaiting_approval');
    if (!isApproved && !hasPendingVerificationSubmission) {
      payload['accountStatus'] = desiredAccountStatus;
      payload['verificationStatus'] = desiredVerificationStatus;
    }
    if (prev['createdAt'] == null && prev['signupDate'] == null) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }
  }

  final writeStopwatch = Stopwatch()..start();
  FabricatorLogger.info('firestore_write_start', {
    'feature': 'auth',
    'route': 'phone_sign_in',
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
      'route': 'phone_sign_in',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': user.uid,
      'durationMs': writeStopwatch.elapsedMilliseconds,
      'traceId': traceId,
    });
  } catch (error) {
    FabricatorLogger.error('firestore_write_error', {
      'feature': 'auth',
      'route': 'phone_sign_in',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': user.uid,
      'durationMs': writeStopwatch.elapsedMilliseconds,
      'traceId': traceId,
      'errorType': error.runtimeType,
    });
    rethrow;
  }

  if (name.isNotEmpty) {
    try {
      await user.updateDisplayName(name);
    } catch (_) {}
  }

  return;
}

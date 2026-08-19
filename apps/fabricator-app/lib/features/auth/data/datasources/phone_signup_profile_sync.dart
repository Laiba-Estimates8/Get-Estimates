import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> mergeFabricatorUserDocAfterPhoneSignIn({
  required User user,
  required String phoneNumber,
  String? fullNameFromSignup,
  String? cityFromSignup,
}) async {
  final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
  final persistedRole = LocalStorageService.instance.selectedAuthRole;
  final selectedRole =
      (persistedRole == 'architect' || persistedRole == 'fabricator'
          ? persistedRole
          : null) ??
      getIt<LoadAuthSignUpDraftUseCase>()().role.name;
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
  final fabricatorDocument = await FirebaseFirestore.instance
      .collection('fabricators')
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
    'selectedRole': selectedRole,
    'selectedRoleAt': FieldValue.serverTimestamp(),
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

  if (!existing.exists) {
    const desiredAccountStatus = 'verification_required';
    const desiredVerificationStatus = 'not_submitted';
    payload['createdAt'] = FieldValue.serverTimestamp();
    payload['role'] = selectedRole;
    payload['roles'] = <String>[selectedRole];
    payload['accountStatus'] = desiredAccountStatus;
    payload['verificationStatus'] = desiredVerificationStatus;
  } else {
    final prev = existing.data() ?? const <String, dynamic>{};
    payload['roles'] = mergeStoredRolesForWrite(
      prev,
      addRoles: <String>[selectedRole],
    );
    // The role selected immediately before authentication is the active
    // workspace for this session. Keeping an older primary role here causes
    // the strict architect/fabricator route guards to send the user back to
    // role selection after OTP completion.
    payload['role'] = selectedRole;
    final canonicalStatuses = buildFabricatorUserStatusFields(
      userData: prev,
      fabricatorData: fabricatorDocument.data(),
      verificationData: verificationDocument.data(),
    );
    payload['accountStatus'] = canonicalStatuses['accountStatus'];
    payload['verificationStatus'] = canonicalStatuses['verificationStatus'];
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

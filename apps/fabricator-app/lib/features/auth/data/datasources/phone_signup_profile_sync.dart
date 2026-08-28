import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> mergeFabricatorUserDocAfterOtpSignIn({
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
    'route': 'otp_sign_in',
    'collection': 'users',
    'documentPath': 'users/{uid}',
    'uid': user.uid,
    'traceId': traceId,
  });
  final existing = await ref.get();
  FabricatorLogger.info(
    existing.exists ? 'firestore_query_success' : 'firestore_query_empty',
    {
      'feature': 'auth',
      'route': 'otp_sign_in',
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
    // Verification collections remain authoritative. Authentication only
    // records identity and adds the requested professional membership.
    if (prev['createdAt'] == null && prev['signupDate'] == null) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }
  }

  final writeStopwatch = Stopwatch()..start();
  FabricatorLogger.info('firestore_write_start', {
    'feature': 'auth',
    'route': 'otp_sign_in',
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
      'route': 'otp_sign_in',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': user.uid,
      'durationMs': writeStopwatch.elapsedMilliseconds,
      'traceId': traceId,
    });
  } on FirebaseException catch (error, stackTrace) {
    FabricatorLogger.error(
      'firestore_write_error',
      {
        'feature': 'auth',
        'route': 'otp_sign_in',
        'collection': 'users',
        'documentPath': 'users/{uid}',
        'uid': user.uid,
        'durationMs': writeStopwatch.elapsedMilliseconds,
        'traceId': traceId,
      },
      error: error,
      stackTrace: stackTrace,
    );
    if (error.code != 'permission-denied') rethrow;

    // Role and approval fields are server-authoritative. Older/deployed rules
    // may reject the richer identity payload, so finish OTP authentication
    // with the owner-editable profile fields instead of failing a valid OTP.
    final ownerProfilePayload = <String, dynamic>{
      'phoneNumber': phoneNumber,
      'phone': phoneNumber,
      'updatedAt': FieldValue.serverTimestamp(),
      if (name.isNotEmpty) 'fullName': name,
      if (name.isNotEmpty) 'name': name,
      if (city.isNotEmpty) 'city': city,
    };
    await ref.set(ownerProfilePayload, SetOptions(merge: true));
    FabricatorLogger.warning('firestore_identity_metadata_deferred', {
      'feature': 'auth',
      'route': 'otp_sign_in',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': user.uid,
      'traceId': traceId,
      'reason': 'server_authoritative_role_fields',
    });
  } catch (error, stackTrace) {
    FabricatorLogger.error(
      'firestore_write_error',
      {
        'feature': 'auth',
        'route': 'otp_sign_in',
        'collection': 'users',
        'documentPath': 'users/{uid}',
        'uid': user.uid,
        'durationMs': writeStopwatch.elapsedMilliseconds,
        'traceId': traceId,
      },
      error: error,
      stackTrace: stackTrace,
    );
    rethrow;
  }

  if (name.isNotEmpty) {
    try {
      await user.updateDisplayName(name);
    } catch (_) {}
  }

  return;
}

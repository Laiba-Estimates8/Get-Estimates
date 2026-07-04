import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> mergeFabricatorUserDocAfterPhoneSignIn({
  required User user,
  required String phoneNumber,
  String? fullNameFromSignup,
  String? cityFromSignup,
}) async {
  final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
  final existing = await ref.get();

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
    if (!isApproved) {
      payload['accountStatus'] = desiredAccountStatus;
      payload['verificationStatus'] = desiredVerificationStatus;
    }
    if (prev['createdAt'] == null && prev['signupDate'] == null) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }
  }

  await ref.set(payload, SetOptions(merge: true));

  if (name.isNotEmpty) {
    try {
      await user.updateDisplayName(name);
    } catch (_) {}
  }

  return;
}

import 'package:app/core/auth/sign_up_flow.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> mergeFabricatorUserDocAfterPhoneSignIn({
  required User user,
  required String phoneNumber,
  String? fullNameFromSignup,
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
    'role': 'fabricator',
  };

  if (name.isNotEmpty) {
    payload['fullName'] = name;
    payload['name'] = name;
  }

  final desiredAccountStatus = SignUpFlow.instance.isAwaitingFabricatorApproval
      ? 'verification_pending'
      : 'verification_required';
  final desiredVerificationStatus =
      SignUpFlow.instance.isAwaitingFabricatorApproval
      ? 'pending'
      : 'not_submitted';

  if (!existing.exists) {
    payload['createdAt'] = FieldValue.serverTimestamp();
    payload['accountStatus'] = desiredAccountStatus;
    payload['verificationStatus'] = desiredVerificationStatus;
  } else {
    final prev = existing.data() ?? const <String, dynamic>{};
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
}

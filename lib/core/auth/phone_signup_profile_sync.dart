import 'package:app/core/auth/sign_up_flow.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Writes `users/{uid}` after phone verification and mirrors name to Auth
/// [User.displayName] when we have a non-empty name.
///
/// [fullNameFromSignup] comes from the sign-up form and/or route args (survives
/// process death better than in-memory [SignUpFlow] alone). Falls back to
/// [User.displayName] (e.g. Google/Apple) when still empty.
Future<void> mergeUserDocAfterPhoneSignIn({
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
  };

  if (name.isNotEmpty) {
    payload['fullName'] = name;
    payload['name'] = name;
  }

  if (!existing.exists) {
    payload['createdAt'] = FieldValue.serverTimestamp();
    payload['role'] = SignUpFlow.instance.selectedRole?.name ?? 'homeOwner';
  } else {
    final prev = existing.data();
    final prevRole = (prev?['role'] as String?)?.trim();
    if (prevRole == null || prevRole.isEmpty) {
      payload['role'] = SignUpFlow.instance.selectedRole?.name ?? 'homeOwner';
    }
    if (prev?['createdAt'] == null && prev?['signupDate'] == null) {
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

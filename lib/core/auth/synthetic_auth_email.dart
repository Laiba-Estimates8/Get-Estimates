import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Login identifiers use `92{10-digit-local}@getestimates.app`.
String syntheticEmailFromTenDigits(String tenDigitLocal) {
  final d = tenDigitLocal.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.length != 10) return '';
  return '92$d@getestimates.app';
}

/// Inverse of [syntheticEmailFromTenDigits] for a full synthetic email string.
String? tenDigitLocalFromSyntheticEmail(String? email) {
  final e = email?.trim();
  if (e == null || e.isEmpty || !e.endsWith('@getestimates.app')) return null;
  final body = e.split('@').first;
  if (body.length == 12 && body.startsWith('92')) return body.substring(2);
  return null;
}

/// Resolves 10-digit local phone for Quick Sign-In (auth email or Firestore).
Future<String?> resolveTenDigitPhoneForUser(User user) async {
  try {
    await user.reload();
  } catch (_) {
    // Session may still be valid without reload.
  }
  final u = FirebaseAuth.instance.currentUser ?? user;
  var email = resolveAuthEmailForPasswordProvider(u);
  email ??= await fetchSyntheticEmailFromUserFirestore(u.uid);
  final fromEmail = tenDigitLocalFromSyntheticEmail(email);
  if (fromEmail != null) return fromEmail;
  try {
    final snap =
        await FirebaseFirestore.instance.collection('users').doc(u.uid).get();
    final d = snap.data();
    if (d == null) return null;
    var raw = (d['phoneNumber'] ?? d['phone'] ?? '')
        .toString()
        .replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.startsWith('92') && raw.length >= 12) raw = raw.substring(2);
    if (raw.length > 10) raw = raw.substring(raw.length - 10);
    return raw.length == 10 ? raw : null;
  } catch (_) {
    return null;
  }
}

/// Email to use with [EmailAuthProvider] for this user.
///
/// Prefers the **password** provider entry (synthetic email) so re-auth works
/// when [User.email] is still the Google/Apple address.
String? resolveAuthEmailForPasswordProvider(User user) {
  for (final p in user.providerData) {
    if (p.providerId == 'password') {
      final e = p.email?.trim();
      if (e != null && e.isNotEmpty) return e;
    }
  }
  final direct = user.email?.trim();
  if (direct != null && direct.isNotEmpty) return direct;
  for (final p in user.providerData) {
    final e = p.email?.trim();
    if (e != null && e.isNotEmpty) return e;
  }
  return null;
}

/// Builds synthetic email from `users/{uid}` phone fields (E.164 or local digits).
Future<String?> fetchSyntheticEmailFromUserFirestore(String uid) async {
  try {
    final snap =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final d = snap.data();
    if (d == null) return null;
    var raw = (d['phoneNumber'] ?? d['phone'] ?? '')
        .toString()
        .replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.isEmpty) return null;
    if (raw.startsWith('92') && raw.length >= 12) {
      raw = raw.substring(2);
    }
    if (raw.length > 10) {
      raw = raw.substring(raw.length - 10);
    }
    if (raw.length != 10) return null;
    return syntheticEmailFromTenDigits(raw);
  } catch (_) {
    return null;
  }
}

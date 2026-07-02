import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

String syntheticEmailFromTenDigits(String tenDigitLocal) {
  final digits = tenDigitLocal.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length != 10) return '';
  return '92$digits@getestimates.app';
}

String? tenDigitLocalFromSyntheticEmail(String? email) {
  final trimmed = email?.trim();
  if (trimmed == null ||
      trimmed.isEmpty ||
      !trimmed.endsWith('@getestimates.app')) {
    return null;
  }
  final body = trimmed.split('@').first;
  if (body.length == 12 && body.startsWith('92')) {
    return body.substring(2);
  }
  return null;
}

Future<String?> resolveTenDigitPhoneForUser(User user) async {
  try {
    await user.reload();
  } catch (_) {}
  final refreshed = FirebaseAuth.instance.currentUser ?? user;
  var email = resolveAuthEmailForPasswordProvider(refreshed);
  email ??= await fetchSyntheticEmailFromUserFirestore(refreshed.uid);
  final fromEmail = tenDigitLocalFromSyntheticEmail(email);
  if (fromEmail != null) return fromEmail;
  try {
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(refreshed.uid)
        .get();
    final data = snap.data();
    if (data == null) return null;
    var raw = (data['phoneNumber'] ?? data['phone'] ?? '')
        .toString()
        .replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.startsWith('92') && raw.length >= 12) raw = raw.substring(2);
    if (raw.length > 10) raw = raw.substring(raw.length - 10);
    return raw.length == 10 ? raw : null;
  } catch (_) {
    return null;
  }
}

String? resolveAuthEmailForPasswordProvider(User user) {
  for (final provider in user.providerData) {
    if (provider.providerId == 'password') {
      final email = provider.email?.trim();
      if (email != null && email.isNotEmpty) return email;
    }
  }
  final direct = user.email?.trim();
  if (direct != null && direct.isNotEmpty) return direct;
  for (final provider in user.providerData) {
    final email = provider.email?.trim();
    if (email != null && email.isNotEmpty) return email;
  }
  return null;
}

Future<String?> fetchSyntheticEmailFromUserFirestore(String uid) async {
  try {
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    final data = snap.data();
    if (data == null) return null;
    var raw = (data['phoneNumber'] ?? data['phone'] ?? '')
        .toString()
        .replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.isEmpty) return null;
    if (raw.startsWith('92') && raw.length >= 12) raw = raw.substring(2);
    if (raw.length > 10) raw = raw.substring(raw.length - 10);
    if (raw.length != 10) return null;
    return syntheticEmailFromTenDigits(raw);
  } catch (_) {
    return null;
  }
}

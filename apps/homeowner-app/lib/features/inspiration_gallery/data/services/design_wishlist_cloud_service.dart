import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DesignWishlistCloudService {
  const DesignWishlistCloudService();

  Future<List<String>> fetchSavedDesignStrings(String _) async {
    final userId = _authenticatedUid();
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .get();
    final raw = snapshot.data()?['savedDesignStrings'];
    if (raw is! List) {
      return const <String>[];
    }
    return raw.whereType<String>().toList(growable: false);
  }

  Future<void> saveSavedDesignStrings(String _, List<String> strings) {
    final userId = _authenticatedUid();
    return FirebaseFirestore.instance.collection('users').doc(userId).set({
      'savedDesignStrings': strings,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String _authenticatedUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) throw StateError('Sign in to access saved designs.');
    return uid;
  }
}

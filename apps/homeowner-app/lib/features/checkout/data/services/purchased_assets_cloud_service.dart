import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PurchasedAssetsCloudService {
  const PurchasedAssetsCloudService();

  Future<List<String>> fetchPurchasedAssetStrings(String _) async {
    final userId = _authenticatedUid();
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .get();
    final raw = snapshot.data()?['purchasedAssetStrings'];
    if (raw is! List) {
      return const <String>[];
    }
    return raw.whereType<String>().toList(growable: false);
  }

  Future<void> savePurchasedAssetStrings(String _, List<String> strings) {
    final userId = _authenticatedUid();
    return FirebaseFirestore.instance.collection('users').doc(userId).set({
      'purchasedAssetStrings': strings,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String _authenticatedUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) throw StateError('Sign in to access purchased assets.');
    return uid;
  }
}

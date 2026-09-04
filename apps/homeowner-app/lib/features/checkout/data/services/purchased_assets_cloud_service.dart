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

  String _authenticatedUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) throw StateError('Sign in to access purchased assets.');
    return uid;
  }
}

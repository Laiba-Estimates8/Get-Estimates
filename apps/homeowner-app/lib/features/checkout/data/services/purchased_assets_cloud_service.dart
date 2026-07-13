import 'package:cloud_firestore/cloud_firestore.dart';

class PurchasedAssetsCloudService {
  const PurchasedAssetsCloudService();

  Future<List<String>> fetchPurchasedAssetStrings(String userId) async {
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

  Future<void> savePurchasedAssetStrings(String userId, List<String> strings) {
    return FirebaseFirestore.instance.collection('users').doc(userId).set({
      'purchasedAssetStrings': strings,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

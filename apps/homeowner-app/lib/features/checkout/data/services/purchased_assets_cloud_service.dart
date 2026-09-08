import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:app/features/checkout/domain/usecases/load_purchased_asset_strings.dart';

class PurchasedAssetsCloudService {
  const PurchasedAssetsCloudService();

  Future<List<String>> fetchPurchasedAssetStrings(String userId) =>
      loadPurchasedAssetStrings(
        requestedUid: userId,
        currentUid: () => FirebaseAuth.instance.currentUser?.uid,
        load: (uid) async {
          final snapshot = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 12));
          final raw = snapshot.data()?['purchasedAssetStrings'];
          return raw is List
              ? raw.whereType<String>().toList(growable: false)
              : const <String>[];
        },
      );
}

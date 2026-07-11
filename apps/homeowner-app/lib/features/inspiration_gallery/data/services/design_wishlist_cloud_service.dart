import 'package:cloud_firestore/cloud_firestore.dart';

class DesignWishlistCloudService {
  const DesignWishlistCloudService();

  Future<List<String>> fetchSavedDesignStrings(String userId) async {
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

  Future<void> saveSavedDesignStrings(String userId, List<String> strings) {
    return FirebaseFirestore.instance.collection('users').doc(userId).set({
      'savedDesignStrings': strings,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

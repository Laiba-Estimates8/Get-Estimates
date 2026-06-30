import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FabricatorUserStateRepository {
  FabricatorUserStateRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  static final FabricatorUserStateRepository instance =
      FabricatorUserStateRepository();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<Map<String, dynamic>?> fetchCurrentUserData({String? uid}) async {
    final resolvedUid = uid ?? _auth.currentUser?.uid;
    if (resolvedUid == null || resolvedUid.isEmpty) return null;
    final snapshot = await _firestore
        .collection('users')
        .doc(resolvedUid)
        .get();
    return snapshot.data();
  }

  Future<String> routeForCurrentUser({String? uid}) async {
    final userData = await fetchCurrentUserData(uid: uid);
    return routeForFabricatorUserState(userData);
  }
}

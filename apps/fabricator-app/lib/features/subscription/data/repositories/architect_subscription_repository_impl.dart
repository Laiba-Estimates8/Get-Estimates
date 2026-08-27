import 'package:app/features/subscription/domain/repositories/architect_subscription_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ArchitectSubscriptionRepositoryImpl
    implements ArchitectSubscriptionRepository {
  ArchitectSubscriptionRepositoryImpl(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Stream<Map<String, dynamic>?> watchCurrentSubscription() {
    final uid = _auth.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) return Stream.value(null);
    return _firestore
        .collection('architect_subscriptions')
        .doc(uid)
        .snapshots()
        .map((snapshot) => snapshot.data());
  }
}

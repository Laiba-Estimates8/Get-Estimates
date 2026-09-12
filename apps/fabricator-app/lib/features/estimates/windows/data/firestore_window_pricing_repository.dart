import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get_estimates_pricing/get_estimates_pricing.dart';
import '../domain/window_pricing_repository.dart';

class FirestoreWindowPricingRepository implements WindowPricingRepository {
  const FirestoreWindowPricingRepository(this._firestore);
  final FirebaseFirestore _firestore;

  @override
  Stream<MaterialPricingDoc> watch() =>
      _firestore.doc('app_config/material_pricing').snapshots().map((snapshot) {
        if (!snapshot.exists) {
          throw StateError('Material pricing is unavailable.');
        }
        return MaterialPricingDoc.fromFirestore(snapshot.data());
      });
}

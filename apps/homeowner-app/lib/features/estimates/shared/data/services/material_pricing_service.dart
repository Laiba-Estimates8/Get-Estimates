import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get_estimates_pricing/get_estimates_pricing.dart';
export 'package:get_estimates_pricing/src/material_pricing_doc.dart';

class MaterialPricingService {
  MaterialPricingService._();

  static Stream<MaterialPricingDoc> watch() {
    return FirebaseFirestore.instance
        .collection('app_config')
        .doc('material_pricing')
        .snapshots()
        .map((s) => MaterialPricingDoc.fromFirestore(s.data()));
  }
}

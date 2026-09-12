import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/repositories/product_pricing_repository.dart';

class FirestoreProductPricingRepository implements ProductPricingRepository {
  const FirestoreProductPricingRepository(this._firestore);
  final FirebaseFirestore _firestore;

  @override
  Stream<double?> watchRate(String productId, {String? pillarLabel}) {
    if (productId.isEmpty || productId.contains('/')) {
      return Stream.value(null);
    }
    return _firestore.collection('products').doc(productId).snapshots().map((
      doc,
    ) {
      return rateFromData(doc.data(), pillarLabel: pillarLabel);
    });
  }

  static double? rateFromData(
    Map<String, dynamic>? data, {
    String? pillarLabel,
  }) {
    if (data == null ||
        data['deletedAt'] != null ||
        ![
          '',
          'active',
          'published',
        ].contains((data['status'] ?? '').toString().toLowerCase()) ||
        data['active'] == false) {
      return null;
    }
    final pillarKey = switch (pillarLabel) {
      'With MS Pillar' => 'with_ms_pillar',
      'Without MS Pillar' => 'without_ms_pillar',
      _ => null,
    };
    final pillarRates = data['materialPricesByPillar'];
    final raw = pillarKey == null
        ? data['materialPricePerSqft']
        : pillarRates is Map
        ? pillarRates[pillarKey]
        : null;
    final rate = raw is num ? raw.toDouble() : double.tryParse('$raw');
    return rate != null && rate.isFinite && rate > 0 ? rate : null;
  }
}

import 'dart:async';

import 'package:app/data/services/material_pricing_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Where the PKR/sq ft rate used on simple area-based estimate screens came from.
enum MaterialEstimateRateSource {
  explicitRouteArg,
  productFirestore,
  adminMaterialPricing,
  codeFallback,
}

/// Resolves material PKR/sq ft from `products/{id}.materialPricePerSqft` or
/// `app_config/material_pricing` (by line id), then [codeFallbackPerSqft].
///
/// Call only when there is no positive explicit rate from route arguments.
class MaterialEstimatePricingSubscription {
  MaterialEstimatePricingSubscription({
    required this.productId,
    required this.adminPricingLineId,
    required this.codeFallbackPerSqft,
    required this.onChanged,
  });

  final String? productId;
  final String adminPricingLineId;
  final double codeFallbackPerSqft;
  final void Function(double ratePerSqft, MaterialEstimateRateSource source)
      onChanged;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _productSub;
  StreamSubscription<MaterialPricingDoc>? _adminSub;

  void start() {
    final pid = productId?.trim() ?? '';
    if (pid.isNotEmpty) {
      _productSub = FirebaseFirestore.instance
          .collection('products')
          .doc(pid)
          .snapshots()
          .listen(_onProductSnapshot, onError: (_) => _ensureAdminStream());
    } else {
      _ensureAdminStream();
    }
  }

  void _onProductSnapshot(DocumentSnapshot<Map<String, dynamic>> snap) {
    final fromProduct = _parseMaterialPrice(snap.data());
    if (fromProduct != null && fromProduct > 0) {
      _adminSub?.cancel();
      _adminSub = null;
      onChanged(fromProduct, MaterialEstimateRateSource.productFirestore);
      return;
    }
    _ensureAdminStream();
  }

  void _ensureAdminStream() {
    if (_adminSub != null) return;
    _adminSub = MaterialPricingService.watch().listen((doc) {
      final r = doc.rateFor(adminPricingLineId);
      if (r > 0) {
        onChanged(r, MaterialEstimateRateSource.adminMaterialPricing);
      } else {
        onChanged(codeFallbackPerSqft, MaterialEstimateRateSource.codeFallback);
      }
    });
  }

  static double? _parseMaterialPrice(Map<String, dynamic>? data) {
    final v = data?['materialPricePerSqft'];
    if (v is num && v >= 0) return v.toDouble();
    return null;
  }

  void dispose() {
    _productSub?.cancel();
    _adminSub?.cancel();
  }
}

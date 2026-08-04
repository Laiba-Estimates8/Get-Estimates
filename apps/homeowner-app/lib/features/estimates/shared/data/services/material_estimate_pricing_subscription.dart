import 'dart:async';

import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Where the PKR/sq ft rate used on simple area-based estimate screens came from.
enum MaterialEstimateRateSource {
  explicitRouteArg,
  productFirestore,
  adminMaterialPricing,
  codeFallback,
}

/// Maps homeowner pillar labels to Firestore keys under `materialPricesByPillar`.
String? materialPricePillarFirestoreKey(String? pillarLabel) {
  switch (pillarLabel?.trim()) {
    case 'With MS Pillar':
      return 'with_ms_pillar';
    case 'Without MS Pillar':
      return 'without_ms_pillar';
    case 'Automatic':
      return 'automatic';
    default:
      return null;
  }
}

/// Resolves material PKR/sq ft from `products/{id}.materialPricesByPillar`,
/// `products/{id}.materialPricePerSqft`, or `app_config/material_pricing`,
/// then [codeFallbackPerSqft].
///
/// Call only when there is no positive explicit rate from route arguments.
class MaterialEstimatePricingSubscription {
  MaterialEstimatePricingSubscription({
    required this.productId,
    required this.adminPricingLineId,
    required this.codeFallbackPerSqft,
    required this.onChanged,
    this.productPillarLabelForMaterialMap,
    this.automationGate = false,
    this.onAutomationPriceChanged,
    this.requireProductPrice = false,
    this.onProductPriceUnavailable,
  });

  final String? productId;

  /// When set (e.g. Main Gate flow), prefer [materialPricesByPillar] using this label.
  final String? productPillarLabelForMaterialMap;

  /// When true, reads `materialPricesByPillar.automatic` as a one-time PKR add-on.
  final bool automationGate;
  final void Function(double fixedPricePkr)? onAutomationPriceChanged;
  final String adminPricingLineId;
  final double codeFallbackPerSqft;
  final bool requireProductPrice;
  final void Function()? onProductPriceUnavailable;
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
      onAutomationPriceChanged?.call(0);
      if (requireProductPrice) {
        onProductPriceUnavailable?.call();
      } else {
        _ensureAdminStream();
      }
    }
  }

  void _onProductSnapshot(DocumentSnapshot<Map<String, dynamic>> snap) {
    onAutomationPriceChanged?.call(
      automationGate ? _fixedAutomationPrice(snap.data()) : 0,
    );
    final fromProduct = _parseMaterialPrice(
      snap.data(),
      pillarLabel: productPillarLabelForMaterialMap,
      allowLegacyPillarFallback:
          !requireProductPrice || productPillarLabelForMaterialMap == null,
    );
    if (fromProduct != null && fromProduct > 0) {
      _adminSub?.cancel();
      _adminSub = null;
      onChanged(fromProduct, MaterialEstimateRateSource.productFirestore);
      return;
    }
    if (requireProductPrice) {
      _adminSub?.cancel();
      _adminSub = null;
      onProductPriceUnavailable?.call();
    } else {
      _ensureAdminStream();
    }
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

  static double? _numFromFirestore(dynamic raw) {
    if (raw is num) {
      if (raw.toDouble() >= 0) return raw.toDouble();
      return null;
    }
    if (raw is String) {
      final v = double.tryParse(raw.trim());
      if (v != null && v >= 0) return v;
    }
    return null;
  }

  static double? _parseMaterialPrice(
    Map<String, dynamic>? data, {
    String? pillarLabel,
    bool allowLegacyPillarFallback = true,
  }) {
    if (data == null) return null;
    final fsKey = materialPricePillarFirestoreKey(pillarLabel);
    if (fsKey != null) {
      final rawMap = data['materialPricesByPillar'];
      if (rawMap is Map) {
        final row = rawMap[fsKey];
        final fromCol = _numFromFirestore(row);
        if (fromCol != null) return fromCol;
      }
      if (!allowLegacyPillarFallback) return null;
    }
    final fromLegacy = _numFromFirestore(data['materialPricePerSqft']);
    if (fromLegacy != null) return fromLegacy;
    return null;
  }

  static double _fixedAutomationPrice(Map<String, dynamic>? data) {
    if (data == null) return 0;
    final rawMap = data['materialPricesByPillar'];
    if (rawMap is! Map) return 0;
    return _numFromFirestore(rawMap['automatic']) ?? 0;
  }

  void dispose() {
    _productSub?.cancel();
    _adminSub?.cancel();
  }
}

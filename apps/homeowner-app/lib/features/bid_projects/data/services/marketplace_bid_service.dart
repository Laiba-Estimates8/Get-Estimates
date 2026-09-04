import 'dart:math';

import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MarketplaceFabricatorWorkCategory {
  const MarketplaceFabricatorWorkCategory({
    required this.code,
    required this.label,
    required this.tradeType,
  });

  final String code;
  final String label;
  final String tradeType;
}

class MarketplaceFabricatorWorkCategoryResolver {
  const MarketplaceFabricatorWorkCategoryResolver._();

  static const aluminumUpvcGlass = MarketplaceFabricatorWorkCategory(
    code: 'FWC-1',
    label: 'Aluminum, uPVC & Glass',
    tradeType: 'aluminum_upvc',
  );

  static const steelAndIron = MarketplaceFabricatorWorkCategory(
    code: 'FWC-2',
    label: 'Steel & Iron',
    tradeType: 'iron_steel',
  );

  static const wood = MarketplaceFabricatorWorkCategory(
    code: 'FWC-3',
    label: 'Wood',
    tradeType: 'wood',
  );

  static const ceilings = MarketplaceFabricatorWorkCategory(
    code: 'FWC-4',
    label: 'Ceilings',
    tradeType: 'ceilings',
  );

  static MarketplaceFabricatorWorkCategory resolve({
    required String scope,
    required Map<String, dynamic> estimatePayload,
  }) {
    final normalizedScope = _normalize(scope);
    final flowLabel = _normalize(
      (estimatePayload['flowLabel'] ?? '').toString(),
    );

    if (normalizedScope == 'windows' ||
        normalizedScope == 'wardrobe panels aluminum' ||
        normalizedScope == 'wardrobe panels' ||
        flowLabel.contains('aluminum panel') ||
        flowLabel.contains('window')) {
      return aluminumUpvcGlass;
    }

    if (normalizedScope == 'ceilings' || flowLabel.contains('ceiling')) {
      return ceilings;
    }

    if (normalizedScope == 'entrance door' ||
        normalizedScope == 'room door' ||
        flowLabel.contains('entrance door') ||
        flowLabel.contains('room door')) {
      return wood;
    }

    return steelAndIron;
  }

  static String _normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
  }
}

class MarketplaceBidService {
  MarketplaceBidService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  String _firstNonEmptyString(List<dynamic> values) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String _normalizeCity(String value) {
    return value.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  Future<String> postBidProject({
    required String scope,
    required String projectTitle,
    required String designId,
    required int estimatedAmountByApp,
    required Map<String, dynamic> estimatePayload,
  }) async {
    final user = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    final uid = user?.uid ?? '';
    if (uid.isEmpty) {
      throw FirebaseAuthException(
        code: 'login-required',
        message:
            'A verified homeowner account is required before posting a project.',
      );
    }

    String homeownerName = '';
    String homeownerPhone = '';
    String homeownerCity = '';
    if (uid.isNotEmpty) {
      try {
        final snap = await _db.collection('users').doc(uid).get();
        final data = snap.data() ?? const <String, dynamic>{};
        homeownerName = (data['fullName'] ?? data['name'] ?? '').toString();
        homeownerPhone = (data['phoneNumber'] ?? data['phone'] ?? '')
            .toString();
        homeownerCity = _firstNonEmptyString([
          data['city'],
          data['location'],
          data['address'],
        ]);
      } catch (_) {
        // best-effort enrichment only
      }
    }

    if (homeownerName.trim().isEmpty && user != null) {
      final dn = user.displayName?.trim();
      if (dn != null && dn.isNotEmpty) homeownerName = dn;
    }
    if (homeownerPhone.trim().isEmpty && user != null) {
      final ph = user.phoneNumber?.trim();
      if (ph != null && ph.isNotEmpty) homeownerPhone = ph;
    }

    final mergedPayload = Map<String, dynamic>.from(estimatePayload);
    if (homeownerCity.trim().isEmpty) {
      throw StateError('Add your city in your profile before finding a fabricator.');
    }
    if (scope.trim().isEmpty || projectTitle.trim().isEmpty) {
      throw StateError('Open a complete estimate before posting it.');
    }
    mergedPayload['budgetPkr'] = estimatedAmountByApp;
    final homeownerCityNormalized = _normalizeCity(homeownerCity);
    final workCategory = MarketplaceFabricatorWorkCategoryResolver.resolve(
      scope: scope,
      estimatePayload: mergedPayload,
    );

    /// Display-only cap for synthetic “views” on the listing card (42–58).
    final syntheticViewCap = 42 + Random().nextInt(17);

    final ref = await _db.collection('bid_projects').add({
      'homeownerId': uid,
      'homeownerName': homeownerName,
      'homeownerPhone': homeownerPhone,
      if (homeownerCity.isNotEmpty) 'homeownerCity': homeownerCity,
      if (homeownerCityNormalized.isNotEmpty)
        'homeownerCityNormalized': homeownerCityNormalized,
      'scope': scope,
      'projectTitle': projectTitle,
      'designId': designId,
      'estimatedAmountByApp': estimatedAmountByApp,
      'estimatePayload': mergedPayload,
      'workCategoryCode': workCategory.code,
      'status': 'Live',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(
        DateTime.now().add(const Duration(days: 7)),
      ),
      'source': 'homeowner_app',
      'syntheticViewCap': syntheticViewCap,
    });
    return ref.id;
  }

  /// True when this design already has a marketplace listing that is still open
  /// (before [expiresAt] and not manually closed).
  Future<bool> hasActiveListingForDesign(String designId) async {
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (uid == null || uid.isEmpty || designId.isEmpty) return false;
    try {
      final snap = await _db
          .collection('bid_projects')
          .where('homeownerId', isEqualTo: uid)
          .where('designId', isEqualTo: designId)
          .limit(8)
          .get();
      final now = DateTime.now();
      for (final doc in snap.docs) {
        final d = doc.data();
        if ((d['acceptedResponseId'] ?? '').toString().trim().isNotEmpty) {
          continue;
        }
        final status = (d['status'] ?? 'Live').toString().toLowerCase();
        if (status == 'closed' || status == 'cancelled') continue;
        final exp = d['expiresAt'];
        if (exp is Timestamp && exp.toDate().isAfter(now)) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}

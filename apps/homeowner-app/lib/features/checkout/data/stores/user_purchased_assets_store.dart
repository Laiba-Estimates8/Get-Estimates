import 'dart:async';
import 'dart:convert';

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/checkout/data/stores/architecture_layout_unlock_store.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:app/features/checkout/domain/entities/checkout_cart_item.dart';
import 'package:app/features/checkout/domain/support/architecture_payment_terms.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

final _purchasedAssetPkrFormatter = NumberFormat('#,##0');

/// e.g. `PKR 5 Remaining` when Term 1 is paid and Term 2 is outstanding.
String? purchasedAssetTerm2RemainingLabel(PurchasedAssetMeta? meta) {
  if (meta == null || !meta.hasOutstandingArchitectureTerm2) return null;
  final amount = meta.architectureTerm2RemainingPkr;
  if (amount <= 0) return null;
  return 'PKR ${_purchasedAssetPkrFormatter.format(amount)} Remaining';
}

/// Top-level (required for [compute]). Parses [purchasedAssetStrings] JSON only.
List<Map<String, String?>> _parsePurchasedAssetRowsIsolate(
  List<String> strings,
) {
  final rows = <Map<String, String?>>[];
  for (final item in strings) {
    final trimmed = item.trim();
    if (trimmed.isEmpty) continue;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) continue;
      final m = Map<String, dynamic>.from(decoded);
      final pid = m['p']?.toString().trim();
      if (pid == null || pid.isEmpty) continue;
      rows.add({
        'p': pid,
        't': m['t']?.toString() ?? '',
        's': m['s']?.toString() ?? '',
        'u': m['u']?.toString() ?? '',
        'a': m['a']?.toString(),
        'c': m['c']?.toString(),
        'cat': m['cat']?.toString(),
        'pt': m['pt']?.toString(),
        'fp': m['fp']?.toString(),
      });
    } catch (_) {
      continue;
    }
  }
  return rows;
}

List<int> _parsePaidArchitectureTerms(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  final terms = <int>{};
  for (final part in raw.split(',')) {
    final value = int.tryParse(part.trim());
    if (value == null) continue;
    if (value == 1 || value == 2) {
      terms.add(value);
    }
  }
  return terms.toList()..sort();
}

/// One paid product saved under Saved → My Assets.
class PurchasedAssetMeta {
  const PurchasedAssetMeta({
    required this.productId,
    required this.title,
    this.subtitle = '',
    this.previewImageUrl = '',
    this.purchasedAtMs,
    this.unitPricePkr,
    this.categoryId,
    this.paidArchitectureTerms = const [],
    this.architectureFullPricePkr,
  });

  final String productId;
  final String title;
  final String subtitle;
  final String previewImageUrl;
  final int? purchasedAtMs;
  final int? unitPricePkr;
  final String? categoryId;
  final List<int> paidArchitectureTerms;
  final int? architectureFullPricePkr;

  bool get isArchitecture => categoryId == 'architecture';

  bool get hasPaidArchitectureTerm1 => paidArchitectureTerms.contains(1);

  bool get hasPaidArchitectureTerm2 => paidArchitectureTerms.contains(2);

  bool get hasOutstandingArchitectureTerm2 =>
      isArchitecture && hasPaidArchitectureTerm1 && !hasPaidArchitectureTerm2;

  int get architectureTerm2RemainingPkr {
    final fullPrice = architectureFullPricePkr ?? unitPricePkr ?? 0;
    if (fullPrice <= 0) return 0;
    return architecturePaymentTermAmount(
      fullPrice,
      ArchitecturePaymentTerm.term2,
    );
  }

  PurchasedAssetMeta copyWith({
    String? title,
    String? subtitle,
    String? previewImageUrl,
    int? purchasedAtMs,
    int? unitPricePkr,
    String? categoryId,
    List<int>? paidArchitectureTerms,
    int? architectureFullPricePkr,
  }) {
    return PurchasedAssetMeta(
      productId: productId,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      previewImageUrl: previewImageUrl ?? this.previewImageUrl,
      purchasedAtMs: purchasedAtMs ?? this.purchasedAtMs,
      unitPricePkr: unitPricePkr ?? this.unitPricePkr,
      categoryId: categoryId ?? this.categoryId,
      paidArchitectureTerms:
          paidArchitectureTerms ?? this.paidArchitectureTerms,
      architectureFullPricePkr:
          architectureFullPricePkr ?? this.architectureFullPricePkr,
    );
  }
}

/// Persists checkout purchases on `users/{uid}.purchasedAssetStrings`.
class PurchasedAssetsStore {
  PurchasedAssetsStore._();

  static final PurchasedAssetsStore instance = PurchasedAssetsStore._();

  static const firestoreField = 'purchasedAssetStrings';

  final ValueNotifier<Map<String, PurchasedAssetMeta>> _assets =
      ValueNotifier<Map<String, PurchasedAssetMeta>>({});

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userDocSub;
  bool _firebaseBound = false;
  bool _applyingRemote = false;

  ValueListenable<Map<String, PurchasedAssetMeta>> get assetsListenable =>
      _assets;

  PurchasedAssetMeta? metaFor(String productId) {
    final id = productId.trim();
    if (id.isEmpty) return null;
    return _assets.value[id];
  }

  bool ownsProduct(String productId) {
    final id = productId.trim();
    if (id.isEmpty) return false;
    return _assets.value.containsKey(id);
  }

  /// Call once after Firebase init so purchases load and stay in sync per UID.
  void ensureFirebaseSyncStarted() {
    if (_firebaseBound) return;
    _firebaseBound = true;
    FirebaseAuth.instance.authStateChanges().listen(_onAuthUser);
    _onAuthUser(FirebaseAuth.instance.currentUser);
  }

  void _onAuthUser(User? user) {
    _userDocSub?.cancel();
    _userDocSub = null;
    if (user == null) {
      _assets.value = {};
      return;
    }
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    HomeownerLogger.debug('firestore_stream_subscribe', <String, Object?>{
      'feature': 'checkout',
      'route': 'checkout_purchased_assets_store',
      'collection': 'users',
      'documentPath': 'users/${user.uid}',
      'operation': 'listen_purchased_assets',
      'uid': user.uid,
      'traceId': HomeownerLogger.activeTraceId,
    });
    _userDocSub = ref.snapshots().listen(
      (snap) {
        unawaited(_applyFromFirestore(snap.data()?[firestoreField]));
      },
      onError: (Object e, StackTrace st) {
        HomeownerLogger.error(
          'firestore_stream_error',
          <String, Object?>{
            'feature': 'checkout',
            'route': 'checkout_purchased_assets_store',
            'collection': 'users',
            'documentPath': 'users/${user.uid}',
            'operation': 'listen_purchased_assets',
            'uid': user.uid,
            'traceId': HomeownerLogger.activeTraceId,
            'errorType': e.runtimeType.toString(),
          },
          error: e,
          stackTrace: st,
        );
        unawaited(
          reportAppError(
            screenName: 'PurchasedAssetsStore',
            operation: 'listenPurchasedAssetsDocument',
            errorCategory: 'PurchasedAssetsFirestoreListenError',
            message: 'Purchased assets Firestore listener failed',
            error: e,
            stackTrace: st,
            severity: ErrorSeverity.medium,
          ),
        );
      },
    );
  }

  Future<void> _applyFromFirestore(dynamic raw) async {
    final stopwatch = Stopwatch()..start();
    if (raw == null) {
      _assets.value = {};
      HomeownerLogger.debug('firestore_stream_event', <String, Object?>{
        'feature': 'checkout',
        'route': 'checkout_purchased_assets_store',
        'collection': 'users',
        'operation': 'listen_purchased_assets',
        'traceId': HomeownerLogger.activeTraceId,
        'assetCount': 0,
        'durationMs': stopwatch.elapsedMilliseconds,
      });
      return;
    }
    if (raw is! List) return;
    final strings = <String>[];
    for (final item in raw) {
      if (item is String) strings.add(item);
    }
    _applyingRemote = true;
    try {
      if (strings.isEmpty) {
        _assets.value = {};
        return;
      }
      final rows = await compute(_parsePurchasedAssetRowsIsolate, strings);
      final next = <String, PurchasedAssetMeta>{};
      for (final row in rows) {
        final pid = row['p'];
        if (pid == null || pid.isEmpty) continue;
        final purchasedAtRaw = row['a'];
        final purchasedAtMs = purchasedAtRaw == null || purchasedAtRaw.isEmpty
            ? null
            : int.tryParse(purchasedAtRaw);
        final priceRaw = row['c'];
        final unitPricePkr = priceRaw == null || priceRaw.isEmpty
            ? null
            : int.tryParse(priceRaw);
        final categoryId = row['cat'];
        final fullPriceRaw = row['fp'];
        final architectureFullPricePkr =
            fullPriceRaw == null || fullPriceRaw.isEmpty
            ? null
            : int.tryParse(fullPriceRaw);
        next[pid] = PurchasedAssetMeta(
          productId: pid,
          title: row['t'] ?? '',
          subtitle: row['s'] ?? '',
          previewImageUrl: row['u'] ?? '',
          purchasedAtMs: purchasedAtMs,
          unitPricePkr: unitPricePkr,
          categoryId: categoryId != null && categoryId.isNotEmpty
              ? categoryId
              : null,
          paidArchitectureTerms: _parsePaidArchitectureTerms(row['pt']),
          architectureFullPricePkr: architectureFullPricePkr,
        );
      }
      _assets.value = next;
      await ArchitectureLayoutUnlockStore.instance.unlockAfterPaidCheckout(
        next.keys,
      );
      HomeownerLogger.debug('firestore_stream_event', <String, Object?>{
        'feature': 'checkout',
        'route': 'checkout_purchased_assets_store',
        'collection': 'users',
        'operation': 'listen_purchased_assets',
        'traceId': HomeownerLogger.activeTraceId,
        'assetCount': next.length,
        'durationMs': stopwatch.elapsedMilliseconds,
      });
    } finally {
      _applyingRemote = false;
    }
  }

  static String encodeEntry(PurchasedAssetMeta meta) {
    final paidTerms = meta.paidArchitectureTerms.toSet().toList()..sort();
    final map = <String, dynamic>{
      'p': meta.productId,
      't': meta.title,
      if (meta.subtitle.trim().isNotEmpty) 's': meta.subtitle.trim(),
      if (meta.previewImageUrl.trim().isNotEmpty)
        'u': meta.previewImageUrl.trim(),
      if (meta.purchasedAtMs != null) 'a': meta.purchasedAtMs,
      if (meta.unitPricePkr != null) 'c': meta.unitPricePkr,
      if (meta.categoryId != null && meta.categoryId!.trim().isNotEmpty)
        'cat': meta.categoryId!.trim(),
      if (paidTerms.isNotEmpty) 'pt': paidTerms.join(','),
      if (meta.architectureFullPricePkr != null)
        'fp': meta.architectureFullPricePkr,
    };
    return jsonEncode(map);
  }

  /// Saves cart lines to the signed-in user's profile after checkout payment.
  Future<void> addFromCheckoutItems(
    Iterable<CartItem> items, {
    ArchitecturePaymentTerm? architectureTermPaid,
  }) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final next = Map<String, PurchasedAssetMeta>.from(_assets.value);
    var changed = false;
    for (final item in items) {
      final pid = item.id.trim();
      if (pid.isEmpty) continue;

      final existing = next[pid];
      final paidTerms = {...?existing?.paidArchitectureTerms};
      if (item.isArchitecture && architectureTermPaid != null) {
        paidTerms.add(architectureTermPaid.termIndex);
      }

      final fullArchitecturePrice = item.isArchitecture
          ? item.linePricePkr
          : existing?.architectureFullPricePkr;

      next[pid] = PurchasedAssetMeta(
        productId: pid,
        title: item.title.trim().isEmpty
            ? (existing?.title ?? 'Purchased design')
            : item.title.trim(),
        subtitle: item.subtitle.trim().isNotEmpty
            ? item.subtitle.trim()
            : (existing?.subtitle ?? ''),
        previewImageUrl: (item.previewImageUrl ?? '').trim().isNotEmpty
            ? item.previewImageUrl!.trim()
            : (existing?.previewImageUrl ?? ''),
        purchasedAtMs: existing?.purchasedAtMs ?? now,
        unitPricePkr: item.unitPricePkr > 0
            ? item.unitPricePkr
            : existing?.unitPricePkr,
        categoryId: item.categoryId ?? existing?.categoryId,
        paidArchitectureTerms: paidTerms.toList()..sort(),
        architectureFullPricePkr: fullArchitecturePrice,
      );
      changed = true;
    }
    if (!changed) return;

    _assets.value = next;
    if (!_applyingRemote) {
      await _persistToFirestore();
    }
    await ArchitectureLayoutUnlockStore.instance.unlockAfterPaidCheckout(
      next.keys,
    );
  }

  Future<void> _persistToFirestore() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    final stopwatch = Stopwatch()..start();
    final strings = _assets.value.values
        .map(encodeEntry)
        .toList(growable: false);
    HomeownerLogger.repositoryWriteStart(
      feature: 'checkout',
      route: 'checkout_purchased_assets_store',
      operation: 'persist_purchased_assets',
      uid: u.uid,
      traceId: HomeownerLogger.activeTraceId,
      fields: <String, Object?>{
        'assetCount': _assets.value.length,
      },
    );
    try {
      await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
        firestoreField: strings,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'checkout',
        route: 'checkout_purchased_assets_store',
        operation: 'persist_purchased_assets',
        durationMs: stopwatch.elapsedMilliseconds,
        uid: u.uid,
        traceId: HomeownerLogger.activeTraceId,
        fields: <String, Object?>{
          'assetCount': _assets.value.length,
        },
      );
    } catch (e, stackTrace) {
      await reportAppError(
        screenName: 'PurchasedAssetsStore',
        operation: 'persistPurchasedAssetsToFirestore',
        errorCategory: 'PurchasedAssetsFirestoreWriteError',
        message: 'Purchased assets Firestore write failed',
        error: e,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
      );
      HomeownerLogger.repositoryWriteError(
        feature: 'checkout',
        route: 'checkout_purchased_assets_store',
        operation: 'persist_purchased_assets',
        durationMs: stopwatch.elapsedMilliseconds,
        error: e,
        uid: u.uid,
        traceId: HomeownerLogger.activeTraceId,
        fields: <String, Object?>{
          'assetCount': _assets.value.length,
        },
        stackTrace: stackTrace,
      );
    }
  }
}

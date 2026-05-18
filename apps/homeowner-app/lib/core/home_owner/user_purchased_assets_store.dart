import 'dart:async';
import 'dart:convert';

import 'package:app/core/home_owner/architecture_layout_unlock_store.dart';
import 'package:app/core/home_owner/cart_store.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Top-level (required for [compute]). Parses [purchasedAssetStrings] JSON only.
List<Map<String, String?>> _parsePurchasedAssetRowsIsolate(List<String> strings) {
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
      });
    } catch (_) {
      continue;
    }
  }
  return rows;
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
  });

  final String productId;
  final String title;
  final String subtitle;
  final String previewImageUrl;
  final int? purchasedAtMs;
  final int? unitPricePkr;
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

  ValueListenable<Map<String, PurchasedAssetMeta>> get assetsListenable => _assets;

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
    _userDocSub = ref.snapshots().listen(
      (snap) {
        unawaited(_applyFromFirestore(snap.data()?[firestoreField]));
      },
      onError: (Object e) => debugPrint('PurchasedAssetsStore listen error: $e'),
    );
  }

  Future<void> _applyFromFirestore(dynamic raw) async {
    if (raw == null) {
      _assets.value = {};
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
        next[pid] = PurchasedAssetMeta(
          productId: pid,
          title: row['t'] ?? '',
          subtitle: row['s'] ?? '',
          previewImageUrl: row['u'] ?? '',
          purchasedAtMs: purchasedAtMs,
          unitPricePkr: unitPricePkr,
        );
      }
      _assets.value = next;
      await ArchitectureLayoutUnlockStore.instance
          .unlockAfterPaidCheckout(next.keys);
    } finally {
      _applyingRemote = false;
    }
  }

  static String encodeEntry(PurchasedAssetMeta meta) {
    final map = <String, dynamic>{
      'p': meta.productId,
      't': meta.title,
      if (meta.subtitle.trim().isNotEmpty) 's': meta.subtitle.trim(),
      if (meta.previewImageUrl.trim().isNotEmpty) 'u': meta.previewImageUrl.trim(),
      if (meta.purchasedAtMs != null) 'a': meta.purchasedAtMs,
      if (meta.unitPricePkr != null) 'c': meta.unitPricePkr,
    };
    return jsonEncode(map);
  }

  /// Saves cart lines to the signed-in user's profile after payment proof.
  Future<void> addFromCheckoutItems(Iterable<CartItem> items) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final next = Map<String, PurchasedAssetMeta>.from(_assets.value);
    var changed = false;
    for (final item in items) {
      final pid = item.id.trim();
      if (pid.isEmpty) continue;
      next[pid] = PurchasedAssetMeta(
        productId: pid,
        title: item.title.trim().isEmpty ? 'Purchased design' : item.title.trim(),
        subtitle: item.subtitle.trim(),
        previewImageUrl: (item.previewImageUrl ?? '').trim(),
        purchasedAtMs: now,
        unitPricePkr: item.unitPricePkr > 0 ? item.unitPricePkr : null,
      );
      changed = true;
    }
    if (!changed) return;

    _assets.value = next;
    if (!_applyingRemote) {
      await _persistToFirestore();
    }
    await ArchitectureLayoutUnlockStore.instance
        .unlockAfterPaidCheckout(next.keys);
  }

  Future<void> _persistToFirestore() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    final strings =
        _assets.value.values.map(encodeEntry).toList(growable: false);
    try {
      await FirebaseFirestore.instance.collection('users').doc(u.uid).set(
        {
          firestoreField: strings,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('PurchasedAssetsStore persist failed: $e');
    }
  }
}

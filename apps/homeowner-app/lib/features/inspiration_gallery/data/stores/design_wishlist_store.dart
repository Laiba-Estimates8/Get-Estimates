import 'dart:async';
import 'dart:convert';

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Top-level (required for [compute]). Parses [savedDesignStrings] JSON only.
List<Map<String, String?>> _parseSavedDesignRowsIsolate(List<String> strings) {
  final r = <Map<String, String?>>[];
  for (final item in strings) {
    final trimmed = item.trim();
    if (trimmed.isEmpty) continue;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) continue;
      final m = Map<String, dynamic>.from(decoded);
      final id = m['i']?.toString();
      if (id == null || id.isEmpty) continue;
      r.add({
        'id': id,
        't': m['t']?.toString() ?? '',
        'u': m['u']?.toString() ?? '',
        'p': m['p']?.toString(),
      });
    } catch (_) {
      r.add({'id': trimmed, 't': 'Saved design', 'u': '', 'p': null});
    }
  }
  return r;
}

/// Metadata for one inspiration item saved from the gallery (My Designs).
class SavedDesignMeta {
  const SavedDesignMeta({
    required this.title,
    this.previewImageUrl = '',
    this.productId,
  });

  final String title;
  final String previewImageUrl;
  final String? productId;
}

/// Persists "hearted" inspiration gallery items on `users/{uid}.savedDesignStrings`
/// (array of JSON strings: id, title, preview URL, optional product id).
class DesignWishlist {
  DesignWishlist._();

  static final DesignWishlist instance = DesignWishlist._();

  static const firestoreField = 'savedDesignStrings';

  final ValueNotifier<Map<String, SavedDesignMeta>> _savedDesigns =
      ValueNotifier<Map<String, SavedDesignMeta>>({});

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userDocSub;
  bool _firebaseBound = false;
  bool _applyingRemote = false;

  ValueListenable<Map<String, SavedDesignMeta>> get savedDesignsListenable =>
      _savedDesigns;

  bool isSaved(String designId) => _savedDesigns.value.containsKey(designId);

  /// Call once after Firebase is initialized so wishlist loads and stays in sync per UID.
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
      _savedDesigns.value = {};
      return;
    }
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    _userDocSub = ref.snapshots().listen(
      (snap) {
        unawaited(_applyFromFirestore(snap.data()?[firestoreField]));
      },
      onError: (Object e, StackTrace st) {
        HomeownerLogger.error(
          'firestore_stream_error',
          <String, Object?>{
            'feature': 'gallery',
            'route': 'homeowner_inspiration_gallery',
            'uid': user.uid,
            'collection': 'users',
            'documentPath': 'users/${user.uid}',
            'operation': 'listenWishlistDocument',
            'errorType': e.runtimeType.toString(),
          },
          error: e,
          stackTrace: st,
        );
        unawaited(
          reportAppError(
            screenName: 'DesignWishlist',
            operation: 'listenWishlistDocument',
            errorCategory: 'WishlistFirestoreListenError',
            message: 'Wishlist Firestore listener failed',
            error: e,
            stackTrace: st,
            severity: ErrorSeverity.medium,
          ),
        );
      },
    );
  }

  Future<void> _applyFromFirestore(dynamic raw) async {
    if (raw == null) {
      _savedDesigns.value = {};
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
        _savedDesigns.value = {};
        return;
      }
      final rows = await compute(_parseSavedDesignRowsIsolate, strings);
      final next = <String, SavedDesignMeta>{};
      for (final row in rows) {
        final id = row['id'];
        if (id == null || id.isEmpty) continue;
        final p = row['p'];
        next[id] = SavedDesignMeta(
          title: row['t'] ?? '',
          previewImageUrl: row['u'] ?? '',
          productId: (p != null && p.isNotEmpty) ? p : null,
        );
      }
      _savedDesigns.value = next;
    } finally {
      _applyingRemote = false;
    }
  }

  static String encodeEntry(String designId, SavedDesignMeta meta) {
    final map = <String, dynamic>{
      'i': designId,
      't': meta.title,
      'u': meta.previewImageUrl,
      if (meta.productId != null && meta.productId!.trim().isNotEmpty)
        'p': meta.productId,
    };
    return jsonEncode(map);
  }

  static MapEntry<String, SavedDesignMeta>? decodeEntry(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) return null;
      final id = decoded['i']?.toString();
      if (id == null || id.isEmpty) return null;
      final title = decoded['t']?.toString() ?? '';
      final url = decoded['u']?.toString() ?? '';
      final pid = decoded['p']?.toString();
      return MapEntry(
        id,
        SavedDesignMeta(
          title: title,
          previewImageUrl: url,
          productId: (pid != null && pid.isNotEmpty) ? pid : null,
        ),
      );
    } catch (_) {
      return MapEntry(trimmed, const SavedDesignMeta(title: 'Saved design'));
    }
  }

  void toggle({
    required String designId,
    required String title,
    String previewImageUrl = '',
    String? productId,
  }) {
    final next = Map<String, SavedDesignMeta>.from(_savedDesigns.value);
    if (next.containsKey(designId)) {
      next.remove(designId);
    } else {
      final pid = productId?.trim();
      next[designId] = SavedDesignMeta(
        title: title,
        previewImageUrl: previewImageUrl.trim(),
        productId: (pid == null || pid.isEmpty) ? null : pid,
      );
    }
    _savedDesigns.value = next;
    if (!_applyingRemote) {
      unawaited(_persistToFirestore());
    }
  }

  Future<void> _persistToFirestore() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    final strings = _savedDesigns.value.entries
        .map((e) => encodeEntry(e.key, e.value))
        .toList();
    try {
      await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
        firestoreField: strings,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'gallery',
        route: 'homeowner_inspiration_gallery',
        operation: 'persistWishlistToFirestore',
        uid: u.uid,
        durationMs: 0,
        error: e,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'users',
          'documentPath': 'users/${u.uid}',
          'wishlistCount': strings.length,
        },
      );
      await reportAppError(
        screenName: 'DesignWishlist',
        operation: 'persistWishlistToFirestore',
        errorCategory: 'WishlistFirestoreWriteError',
        message: 'Wishlist Firestore write failed',
        error: e,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
      );
    }
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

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
        final raw = snap.data()?[firestoreField];
        _applyFromFirestore(raw);
      },
      onError: (Object e) => debugPrint('DesignWishlist listen error: $e'),
    );
  }

  void _applyFromFirestore(dynamic raw) {
    _applyingRemote = true;
    try {
      if (raw == null) {
        _savedDesigns.value = {};
        return;
      }
      if (raw is! List) return;
      final next = <String, SavedDesignMeta>{};
      for (final item in raw) {
        if (item is! String) continue;
        final decoded = decodeEntry(item);
        if (decoded != null) next[decoded.key] = decoded.value;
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
      await FirebaseFirestore.instance.collection('users').doc(u.uid).set(
        {
          firestoreField: strings,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('DesignWishlist persist failed: $e');
    }
  }
}

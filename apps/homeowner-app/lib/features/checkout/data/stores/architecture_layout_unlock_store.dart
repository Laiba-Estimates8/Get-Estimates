import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists Firestore [`products`] ids whose layout-plan thumbnails should no
/// longer be blurred after the homeowner submits checkout payment proof.
///
/// Wired to optimistic client unlock (no backend order id yet — see checkout flow).
final class ArchitectureLayoutUnlockStore extends ChangeNotifier {
  ArchitectureLayoutUnlockStore._();

  static final ArchitectureLayoutUnlockStore instance =
      ArchitectureLayoutUnlockStore._();

  static const _prefsKey = 'architecture_layout_plan_unlock_products_v1';

  SharedPreferences? _prefs;
  final Set<String> _ids = {};
  bool _loaded = false;

  bool get isReady => _loaded;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    _ids.clear();
    for (final raw in p.getStringList(_prefsKey) ?? const <String>[]) {
      final t = raw.trim();
      if (t.isNotEmpty) {
        _ids.add(t);
      }
    }
    _loaded = true;
    notifyListeners();
  }

  bool isUnlocked(String productId) {
    final t = productId.trim();
    if (t.isEmpty) return false;
    return _ids.contains(t);
  }

  /// Called after payment proof succeeds; unlocks gated layout images for listed
  /// [`products`] document ids from the checkout cart snapshot.
  Future<void> unlockAfterPaidCheckout(Iterable<String> productIds) async {
    await ensureLoaded();
    var changed = false;
    for (final raw in productIds) {
      final t = raw.trim();
      if (t.isEmpty) continue;
      if (_ids.add(t)) changed = true;
    }
    if (!changed || _prefs == null) return;
    final next = [..._ids]..sort();
    await _prefs!.setStringList(_prefsKey, next);
    notifyListeners();
  }
}

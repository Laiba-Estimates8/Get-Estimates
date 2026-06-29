import 'dart:async' show unawaited;
import 'dart:convert';

import 'package:app/core/utils/app_debug_log.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Single line in the homeowner cart.
///
/// Created with concrete pricing so the checkout page can render totals
/// without re-querying any pricing service.
@immutable
class CartItem {
  const CartItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.unitPricePkr,
    required this.quantity,
    this.imageAsset,
    this.previewImageUrl,
    this.categoryId,
  });

  /// Stable identifier (Firestore product/design id once wired). Cart entries
  /// are merged by [id] so adding the same product twice bumps [quantity].
  final String id;
  final String title;
  final String subtitle;
  final int unitPricePkr;
  final int quantity;

  /// Optional preview asset (raster). Falls back to a category glyph when null.
  final String? imageAsset;

  /// Optional remote preview (Firestore / Storage URL) for profile assets.
  final String? previewImageUrl;

  /// Homeowner module id (e.g. `architecture`) when known at add-to-cart time.
  final String? categoryId;

  bool get isArchitecture => categoryId == 'architecture';

  CartItem copyWith({int? quantity}) {
    return CartItem(
      id: id,
      title: title,
      subtitle: subtitle,
      unitPricePkr: unitPricePkr,
      quantity: quantity ?? this.quantity,
      imageAsset: imageAsset,
      previewImageUrl: previewImageUrl,
      categoryId: categoryId,
    );
  }

  int get linePricePkr => unitPricePkr * quantity;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'unitPricePkr': unitPricePkr,
      'quantity': quantity,
      if (imageAsset != null && imageAsset!.trim().isNotEmpty)
        'imageAsset': imageAsset,
      if (previewImageUrl != null && previewImageUrl!.trim().isNotEmpty)
        'previewImageUrl': previewImageUrl,
      if (categoryId != null && categoryId!.trim().isNotEmpty)
        'categoryId': categoryId,
    };
  }

  static CartItem? fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    if (id.isEmpty) return null;
    final title = json['title']?.toString() ?? '';
    final subtitle = json['subtitle']?.toString() ?? '';
    final unitPricePkr = _readInt(json['unitPricePkr']);
    final quantity = _readInt(json['quantity']);
    if (unitPricePkr == null || quantity == null || quantity < 1) return null;
    final imageAsset = json['imageAsset']?.toString();
    final previewImageUrl = json['previewImageUrl']?.toString();
    final categoryId = json['categoryId']?.toString();
    return CartItem(
      id: id,
      title: title,
      subtitle: subtitle,
      unitPricePkr: unitPricePkr,
      quantity: quantity,
      imageAsset: imageAsset != null && imageAsset.trim().isNotEmpty
          ? imageAsset.trim()
          : null,
      previewImageUrl: previewImageUrl != null && previewImageUrl.trim().isNotEmpty
          ? previewImageUrl.trim()
          : null,
      categoryId: categoryId != null && categoryId.trim().isNotEmpty
          ? categoryId.trim()
          : null,
    );
  }

  static int? _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}

/// Device-local cart persisted in [SharedPreferences].
///
/// Survives logout and app restarts. Acts as a lightweight repository: the View
/// never mutates [_items] — it dispatches [add] / [increment] / [decrement] /
/// [remove] / [clear], then state flows back via [notifyListeners] (and the
/// cheaper [itemCountListenable] for tiny consumers like the FAB badge).
class CartStore extends ChangeNotifier {
  CartStore._();

  static final CartStore instance = CartStore._();

  static const _prefsKey = 'home_owner_cart_items_v1';

  final List<CartItem> _items = [];
  SharedPreferences? _prefs;
  bool _loaded = false;
  Future<void>? _loading;

  /// Cheap rebuild source for tiny consumers (e.g. floating cart badge),
  /// so a count change does not rebuild the whole shell or checkout list.
  final ValueNotifier<int> itemCountListenable = ValueNotifier<int>(0);

  bool get isReady => _loaded;

  List<CartItem> get items => List.unmodifiable(_items);
  int get totalQuantity => _items.fold(0, (sum, it) => sum + it.quantity);
  int get subtotalPkr => _items.fold(0, (sum, it) => sum + it.linePricePkr);
  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;

  /// Restores the cart from local storage. Safe to call multiple times.
  Future<void> ensureLoaded() {
    _loading ??= _loadFromDisk();
    return _loading!;
  }

  Future<void> _loadFromDisk() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    _items.clear();
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is! Map) continue;
            final item = CartItem.fromJson(Map<String, dynamic>.from(entry));
            if (item != null) {
              _items.add(item);
            }
          }
        }
      } catch (error, stackTrace) {
        appDebugLog('[CartStore] Failed to restore cart: $error');
        appDebugStack(stackTrace: stackTrace);
      }
    }
    _loaded = true;
    itemCountListenable.value = totalQuantity;
    notifyListeners();
  }

  void add(CartItem item) {
    final idx = _items.indexWhere((it) => it.id == item.id);
    if (idx >= 0) {
      final current = _items[idx];
      _items[idx] = current.copyWith(
        quantity: current.quantity + item.quantity,
      );
    } else {
      _items.add(item);
    }
    _afterMutation();
  }

  void increment(String id) {
    final idx = _items.indexWhere((it) => it.id == id);
    if (idx < 0) return;
    final current = _items[idx];
    _items[idx] = current.copyWith(quantity: current.quantity + 1);
    _afterMutation();
  }

  void decrement(String id) {
    final idx = _items.indexWhere((it) => it.id == id);
    if (idx < 0) return;
    final current = _items[idx];
    if (current.quantity <= 1) {
      _items.removeAt(idx);
    } else {
      _items[idx] = current.copyWith(quantity: current.quantity - 1);
    }
    _afterMutation();
  }

  void remove(String id) {
    _items.removeWhere((it) => it.id == id);
    _afterMutation();
  }

  void clear() {
    _items.clear();
    _afterMutation();
  }

  void _afterMutation() {
    itemCountListenable.value = totalQuantity;
    notifyListeners();
    unawaited(_persist());
  }

  Future<void> _persist() async {
    if (!_loaded) return;
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      _prefs = prefs;
      final encoded = jsonEncode(_items.map((item) => item.toJson()).toList());
      await prefs.setString(_prefsKey, encoded);
    } catch (error, stackTrace) {
      appDebugLog('[CartStore] Failed to persist cart: $error');
      appDebugStack(stackTrace: stackTrace);
    }
  }
}

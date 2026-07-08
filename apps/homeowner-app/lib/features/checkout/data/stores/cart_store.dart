import 'dart:async' show unawaited;
import 'dart:convert';

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/checkout/domain/entities/checkout_cart_item.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    final stopwatch = Stopwatch()..start();
    HomeownerLogger.repositoryLoadStart(
      feature: 'checkout',
      route: 'checkout_cart_store',
      operation: 'restore_local_cart',
      traceId: HomeownerLogger.activeTraceId,
    );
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
        HomeownerLogger.repositoryLoadError(
          feature: 'checkout',
          route: 'checkout_cart_store',
          operation: 'restore_local_cart',
          durationMs: stopwatch.elapsedMilliseconds,
          error: error,
          traceId: HomeownerLogger.activeTraceId,
          fields: <String, Object?>{
            'storage': 'shared_preferences',
            'prefsKey': _prefsKey,
          },
          stackTrace: stackTrace,
        );
      }
    }
    _loaded = true;
    itemCountListenable.value = totalQuantity;
    notifyListeners();
    HomeownerLogger.repositoryLoadSuccess(
      feature: 'checkout',
      route: 'checkout_cart_store',
      operation: 'restore_local_cart',
      durationMs: stopwatch.elapsedMilliseconds,
      traceId: HomeownerLogger.activeTraceId,
      fields: <String, Object?>{
        'storage': 'shared_preferences',
        'prefsKey': _prefsKey,
        'itemCount': _items.length,
        'quantity': totalQuantity,
      },
    );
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
    final stopwatch = Stopwatch()..start();
    HomeownerLogger.repositoryWriteStart(
      feature: 'checkout',
      route: 'checkout_cart_store',
      operation: 'persist_local_cart',
      traceId: HomeownerLogger.activeTraceId,
      fields: <String, Object?>{
        'storage': 'shared_preferences',
        'prefsKey': _prefsKey,
        'itemCount': _items.length,
        'quantity': totalQuantity,
      },
    );
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      _prefs = prefs;
      final encoded = jsonEncode(_items.map((item) => item.toJson()).toList());
      await prefs.setString(_prefsKey, encoded);
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'checkout',
        route: 'checkout_cart_store',
        operation: 'persist_local_cart',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: HomeownerLogger.activeTraceId,
        fields: <String, Object?>{
          'storage': 'shared_preferences',
          'prefsKey': _prefsKey,
          'itemCount': _items.length,
          'quantity': totalQuantity,
        },
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'checkout',
        route: 'checkout_cart_store',
        operation: 'persist_local_cart',
        durationMs: stopwatch.elapsedMilliseconds,
        error: error,
        traceId: HomeownerLogger.activeTraceId,
        fields: <String, Object?>{
          'storage': 'shared_preferences',
          'prefsKey': _prefsKey,
        },
        stackTrace: stackTrace,
      );
    }
  }
}

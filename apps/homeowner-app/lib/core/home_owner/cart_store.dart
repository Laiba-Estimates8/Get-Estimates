import 'package:flutter/foundation.dart';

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

  CartItem copyWith({int? quantity}) {
    return CartItem(
      id: id,
      title: title,
      subtitle: subtitle,
      unitPricePkr: unitPricePkr,
      quantity: quantity ?? this.quantity,
      imageAsset: imageAsset,
    );
  }

  int get linePricePkr => unitPricePkr * quantity;
}

/// In-memory single source of truth for the homeowner cart.
///
/// Acts as a lightweight repository: the View never mutates [_items] —
/// it dispatches [add] / [increment] / [decrement] / [remove] / [clear],
/// then state flows back via [notifyListeners] (and the cheaper
/// [itemCountListenable] for tiny consumers like the FAB badge).
///
/// TODO: Wire to Firestore (orders + active cart) when the product flows
/// (estimates, inspiration gallery purchases, etc.) start dispatching here.
class CartStore extends ChangeNotifier {
  CartStore._() {
    _seedSampleItems();
  }

  static final CartStore instance = CartStore._();

  final List<CartItem> _items = [];

  /// Cheap rebuild source for tiny consumers (e.g. floating cart badge),
  /// so a count change does not rebuild the whole shell or checkout list.
  final ValueNotifier<int> itemCountListenable = ValueNotifier<int>(0);

  List<CartItem> get items => List.unmodifiable(_items);
  int get totalQuantity => _items.fold(0, (sum, it) => sum + it.quantity);
  int get subtotalPkr => _items.fold(0, (sum, it) => sum + it.linePricePkr);
  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;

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
  }

  /// Pre-fills the cart with representative Architecture / Furnishing lines so
  /// checkout can be exercised before product flows call [add].
  /// Remove once real product flows dispatch into [add].
  void _seedSampleItems() {
    _items.addAll(const [
      CartItem(
        id: 'sample_main_gate_italian',
        title: 'Italian Main Gate',
        subtitle: 'Architecture · 8 ft × 6 ft · MS + aluminum',
        unitPricePkr: 145000,
        quantity: 1,
        imageAsset: 'assets/images/front_elevation_italian.png',
      ),
      CartItem(
        id: 'sample_front_victorian',
        title: 'Victorian Front Elevation',
        subtitle: 'Architecture · Façade package · Decorative accents',
        unitPricePkr: 198000,
        quantity: 1,
        imageAsset: 'assets/images/front_elevation_victorian.png',
      ),
      CartItem(
        id: 'sample_window_upvc_casement',
        title: 'UPVC Casement Window',
        subtitle: 'Furnishing · 4 ft × 4 ft · Double glazed',
        unitPricePkr: 32500,
        quantity: 2,
        imageAsset: 'assets/images/window_type_gallery_1.png',
      ),
      CartItem(
        id: 'sample_wardrobe_panels',
        title: 'Floor-to-ceiling Wardrobe',
        subtitle: 'Furnishing · Aluminum · Frosted glass panels',
        unitPricePkr: 92000,
        quantity: 1,
        imageAsset: 'assets/images/frame_12_aluminum_preview.png',
      ),
    ]);
    itemCountListenable.value = totalQuantity;
  }
}

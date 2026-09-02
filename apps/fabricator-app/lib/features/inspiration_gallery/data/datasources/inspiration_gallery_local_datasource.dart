import 'dart:async';

import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InspirationGalleryLocalDataSource {
  InspirationGalleryLocalDataSource({
    this.cacheLifetime = const Duration(minutes: 5),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const _cachedGalleryItemsKey = 'inspiration.cachedGalleryItems.v4';
  static const _cachedGallerySavedAtKey =
      'inspiration.cachedGalleryItems.savedAt.v4';
  static const _savedWishlistKey = 'inspiration.savedWishlist';

  final Duration cacheLifetime;
  final DateTime Function() _now;
  final StreamController<List<InspirationGalleryItemModel>> _itemsController =
      StreamController<List<InspirationGalleryItemModel>>.broadcast();

  Stream<List<InspirationGalleryItemModel>> watchGalleryItems() async* {
    yield await loadCachedGalleryItems(allowExpired: true);
    yield* _itemsController.stream;
  }

  Future<List<InspirationGalleryItemModel>> loadCachedGalleryItems({
    bool allowExpired = false,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    if (!allowExpired) {
      final savedAtMs = preferences.getInt(_cachedGallerySavedAtKey);
      if (savedAtMs == null ||
          _now().difference(DateTime.fromMillisecondsSinceEpoch(savedAtMs)) >
              cacheLifetime) {
        return const <InspirationGalleryItemModel>[];
      }
    }
    return InspirationGalleryItemModel.decodeList(
      preferences.getString(_cachedGalleryItemsKey),
    );
  }

  Future<void> saveCachedGalleryItems(
    List<InspirationGalleryItemModel> items,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _cachedGalleryItemsKey,
      InspirationGalleryItemModel.encodeList(items),
    );
    await preferences.setInt(
      _cachedGallerySavedAtKey,
      _now().millisecondsSinceEpoch,
    );
    if (!_itemsController.isClosed) {
      _itemsController.add(
        List<InspirationGalleryItemModel>.unmodifiable(items),
      );
    }
  }

  Future<Map<String, String>> loadWishlist() async {
    final preferences = await SharedPreferences.getInstance();
    final raw =
        preferences.getStringList(_savedWishlistKey) ?? const <String>[];
    final map = <String, String>{};
    for (final entry in raw) {
      final parts = entry.split('|');
      if (parts.isEmpty || parts.first.trim().isEmpty) continue;
      map[parts.first] = parts.length > 1 ? parts.sublist(1).join('|') : '';
    }
    return map;
  }

  Future<void> saveWishlist(Map<String, String> items) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = items.entries
        .map((entry) => '${entry.key}|${entry.value}')
        .toList(growable: false);
    await preferences.setStringList(_savedWishlistKey, encoded);
  }
}

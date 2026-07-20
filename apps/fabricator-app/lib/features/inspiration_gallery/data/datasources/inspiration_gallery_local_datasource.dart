import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InspirationGalleryLocalDataSource {
  static const _cachedGalleryItemsKey = 'inspiration.cachedGalleryItems.v2';
  static const _savedWishlistKey = 'inspiration.savedWishlist';

  Future<List<InspirationGalleryItemModel>> loadCachedGalleryItems() async {
    final preferences = await SharedPreferences.getInstance();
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

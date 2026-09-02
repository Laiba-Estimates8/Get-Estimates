import 'dart:async';
<<<<<<< HEAD

import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

=======
import 'dart:convert';

import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CachedInspirationCarouselPage {
  const CachedInspirationCarouselPage({
    required this.items,
    required this.totalCount,
    required this.nextCursor,
    required this.hasMore,
    required this.savedAt,
  });

  final List<InspirationGalleryItemModel> items;
  final int totalCount;
  final String nextCursor;
  final bool hasMore;
  final DateTime savedAt;
}

>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
class InspirationGalleryLocalDataSource {
  InspirationGalleryLocalDataSource({
    this.cacheLifetime = const Duration(minutes: 5),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const _cachedGalleryItemsKey = 'inspiration.cachedGalleryItems.v4';
  static const _cachedGallerySavedAtKey =
      'inspiration.cachedGalleryItems.savedAt.v4';
  static const _savedWishlistKey = 'inspiration.savedWishlist';
<<<<<<< HEAD
=======
  static const _carouselCacheVersion = 'v1';
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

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

<<<<<<< HEAD
=======
  Future<CachedInspirationCarouselPage?> loadCachedCarouselPage(
    InspirationFeedSurface surface,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_carouselKey(surface));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final data = Map<String, dynamic>.from(decoded);
      final items = (data['items'] as List? ?? const <Object>[])
          .whereType<Map>()
          .map(
            (item) => InspirationGalleryItemModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((item) => item.id.isNotEmpty && item.imageUrl.isNotEmpty)
          .toList(growable: false);
      final savedAtMs = (data['savedAtMs'] as num?)?.toInt();
      if (items.isEmpty || savedAtMs == null) return null;
      return CachedInspirationCarouselPage(
        items: items,
        totalCount: (data['totalCount'] as num?)?.toInt() ?? items.length,
        nextCursor: (data['nextCursor'] ?? '').toString(),
        hasMore: data['hasMore'] == true,
        savedAt: DateTime.fromMillisecondsSinceEpoch(savedAtMs),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedCarouselPage(
    InspirationFeedSurface surface, {
    required List<InspirationGalleryItemModel> items,
    required int totalCount,
    required String nextCursor,
    required bool hasMore,
  }) async {
    if (items.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _carouselKey(surface),
      jsonEncode(<String, Object?>{
        'items': items.map((item) => item.toJson()).toList(growable: false),
        'totalCount': totalCount,
        'nextCursor': nextCursor,
        'hasMore': hasMore,
        'savedAtMs': _now().millisecondsSinceEpoch,
      }),
    );
  }

  String _carouselKey(InspirationFeedSurface surface) =>
      'inspiration.carousel.${surface.wireValue}.$_carouselCacheVersion';

>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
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

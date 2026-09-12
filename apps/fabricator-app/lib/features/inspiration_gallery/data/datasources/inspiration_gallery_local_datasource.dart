import 'dart:async';
import 'dart:convert';

import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get_estimates_media/get_estimates_media.dart'
    show isCarouselThumbnailUri;

List<InspirationGalleryItemModel> _decodeGalleryItems(String? raw) =>
    InspirationGalleryItemModel.decodeList(raw);

String _encodeGalleryItems(List<Map<String, dynamic>> items) =>
    jsonEncode(items);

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

class InspirationGalleryLocalDataSource {
  InspirationGalleryLocalDataSource({
    this.cacheLifetime = const Duration(minutes: 5),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const _cachedGalleryItemsKey = 'inspiration.cachedGalleryItems.v5';
  static const _withdrawnGalleryIdsKey = 'inspiration.withdrawnGalleryIds.v1';
  static const _cachedGallerySavedAtKey =
      'inspiration.cachedGalleryItems.savedAt.v5';
  static const _cachedGalleryCompleteKey =
      'inspiration.cachedGalleryItems.complete.v5';
  static const _cachedGalleryItemCountKey =
      'inspiration.cachedGalleryItems.itemCount.v5';
  static const _isolateDecodeThreshold = 128 * 1024;
  static const _isolateEncodeItemThreshold = 200;
  static String _savedWishlistKey(String ownerId) =>
      'inspiration.savedWishlist.v2.${Uri.encodeComponent(ownerId)}';
  static const _carouselCacheVersion = 'spaceDesigner.v2';

  final Duration cacheLifetime;
  final DateTime Function() _now;
  final StreamController<List<InspirationGalleryItemModel>> _itemsController =
      StreamController<List<InspirationGalleryItemModel>>.broadcast();
  List<InspirationGalleryItemModel>? _memoryItems;
  Future<List<InspirationGalleryItemModel>>? _cacheLoadInFlight;
  Future<void> _catalogWrites = Future<void>.value();
  final _withdrawals = StreamController<void>.broadcast();
  Stream<void> watchWithdrawals() => _withdrawals.stream;

  Future<List<InspirationGalleryItemModel>> excludeWithdrawn(
    List<InspirationGalleryItemModel> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final ids =
        prefs.getStringList(_withdrawnGalleryIdsKey)?.toSet() ?? <String>{};
    return items
        .where((item) => !ids.contains(item.id))
        .toList(growable: false);
  }

  Future<void> _enqueueCatalogWrite(Future<void> Function() action) {
    final next = _catalogWrites.then((_) => action());
    _catalogWrites = next.catchError((Object _) {});
    return next;
  }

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
    final memoryItems = _memoryItems;
    if (memoryItems != null) {
      final withdrawn =
          preferences.getStringList(_withdrawnGalleryIdsKey)?.toSet() ??
          <String>{};
      return memoryItems
          .where((item) => !withdrawn.contains(item.id))
          .toList(growable: false);
    }

    final existing = _cacheLoadInFlight;
    if (existing != null) return existing;

    final raw = preferences.getString(_cachedGalleryItemsKey);
    final load = raw != null && raw.length >= _isolateDecodeThreshold
        ? compute(_decodeGalleryItems, raw)
        : Future<List<InspirationGalleryItemModel>>.value(
            InspirationGalleryItemModel.decodeList(raw),
          );
    _cacheLoadInFlight = load;
    try {
      final decoded = await load;
      final withdrawn =
          preferences.getStringList(_withdrawnGalleryIdsKey)?.toSet() ??
          <String>{};
      final items = List<InspirationGalleryItemModel>.unmodifiable(
        decoded.where((item) => !withdrawn.contains(item.id)),
      );
      _memoryItems = items;
      return items;
    } finally {
      if (identical(_cacheLoadInFlight, load)) _cacheLoadInFlight = null;
    }
  }

  Future<DateTime?> latestGalleryCachedAt() async {
    final preferences = await SharedPreferences.getInstance();
    final savedAtMs = preferences.getInt(_cachedGallerySavedAtKey);
    return savedAtMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(savedAtMs);
  }

  Future<int> cachedGalleryItemCount() async {
    final memoryItems = _memoryItems;
    if (memoryItems != null) return memoryItems.length;
    final preferences = await SharedPreferences.getInstance();
    final savedCount = preferences.getInt(_cachedGalleryItemCountKey);
    if (savedCount != null) return savedCount;
    return (await loadCachedGalleryItems(allowExpired: true)).length;
  }

  Future<bool> isGalleryCacheComplete() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_cachedGalleryCompleteKey) ?? false;
  }

  Future<void> saveCachedGalleryItems(
    List<InspirationGalleryItemModel> items, {
    DateTime? fetchedAt,
    bool isComplete = true,
  }) => _enqueueCatalogWrite(
    () => _saveCachedGalleryItems(
      items,
      fetchedAt: fetchedAt,
      isComplete: isComplete,
    ),
  );

  Future<void> _saveCachedGalleryItems(
    List<InspirationGalleryItemModel> items, {
    DateTime? fetchedAt,
    bool isComplete = true,
  }) async {
    if (items.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    final withdrawn =
        preferences.getStringList(_withdrawnGalleryIdsKey)?.toSet() ??
        <String>{};
    items = items
        .where((item) => !withdrawn.contains(item.id))
        .toList(growable: false);
    final frozenItems = List<InspirationGalleryItemModel>.unmodifiable(items);
    final encodedItems = items.length >= _isolateEncodeItemThreshold
        ? await compute(
            _encodeGalleryItems,
            items.map((item) => item.toJson()).toList(growable: false),
          )
        : InspirationGalleryItemModel.encodeList(items);
    await preferences.setString(_cachedGalleryItemsKey, encodedItems);
    await preferences.setInt(
      _cachedGallerySavedAtKey,
      (fetchedAt ?? _now()).millisecondsSinceEpoch,
    );
    await preferences.setBool(_cachedGalleryCompleteKey, isComplete);
    await preferences.setInt(_cachedGalleryItemCountKey, items.length);
    _memoryItems = frozenItems;
    if (!_itemsController.isClosed) {
      _itemsController.add(frozenItems);
    }
  }

  Future<void> removePublishedDesign(String publicationId) =>
      _enqueueCatalogWrite(() async {
        final preferences = await SharedPreferences.getInstance();
        final cached = await loadCachedGalleryItems(allowExpired: true);
        final ids =
            preferences.getStringList(_withdrawnGalleryIdsKey)?.toSet() ??
            <String>{};
        ids.addAll([publicationId, 'gallery_$publicationId']);
        await preferences.setStringList(_withdrawnGalleryIdsKey, ids.toList());
        if (cached.isNotEmpty) {
          await _saveCachedGalleryItems(
            cached,
            fetchedAt: await latestGalleryCachedAt(),
            isComplete: await isGalleryCacheComplete(),
          );
        }
        _withdrawals.add(null);
      });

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
      final rawItems = (data['items'] as List? ?? const <Object>[])
          .whereType<Map>()
          .map(
            (item) => InspirationGalleryItemModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where(
            (item) =>
                item.id.isNotEmpty && isCarouselThumbnailUri(item.imageUrl),
          )
          .toList(growable: false);
      final items = await excludeWithdrawn(rawItems);
      if (items.isEmpty) return null;
      final savedAtMs = (data['savedAtMs'] as num?)?.toInt();
      if (savedAtMs == null) return null;
      return CachedInspirationCarouselPage(
        items: items,
        totalCount:
            (((data['totalCount'] as num?)?.toInt() ?? rawItems.length) -
                    (rawItems.length - items.length))
                .clamp(0, 2147483647),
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

  Future<Map<String, String>> loadWishlist({String ownerId = 'guest'}) async {
    final preferences = await SharedPreferences.getInstance();
    final raw =
        preferences.getStringList(_savedWishlistKey(ownerId)) ??
        const <String>[];
    final map = <String, String>{};
    for (final entry in raw) {
      final parts = entry.split('|');
      if (parts.isEmpty || parts.first.trim().isEmpty) continue;
      map[parts.first] = parts.length > 1 ? parts.sublist(1).join('|') : '';
    }
    return map;
  }

  Future<void> saveWishlist(
    Map<String, String> items, {
    String ownerId = 'guest',
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = items.entries
        .map((entry) => '${entry.key}|${entry.value}')
        .toList(growable: false);
    await preferences.setStringList(_savedWishlistKey(ownerId), encoded);
  }
}

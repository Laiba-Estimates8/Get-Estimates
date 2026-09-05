import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_datasource.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_carousel_page.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InspirationGalleryRepositoryImpl implements InspirationGalleryRepository {
  InspirationGalleryRepositoryImpl(this._remote, this._local);

  static const Duration cacheStaleAfter = Duration(hours: 6);
  static const Duration carouselCacheStaleAfter = Duration(minutes: 5);

  final InspirationGalleryRemoteDataSource _remote;
  final InspirationGalleryLocalDataSource _local;
  Future<void>? _refreshInFlight;
  final Map<InspirationFeedSurface, Future<void>> _carouselRefreshes = {};

  @override
  Stream<List<InspirationGalleryItem>> watchGalleryItems() =>
      _local.watchGalleryItems().map(
        (items) => items.map((item) => item.toEntity()).toList(growable: false),
      );

  @override
  Future<Result<List<InspirationGalleryItem>>> loadGallery({
    bool forceRefresh = false,
  }) async {
    try {
      if (!forceRefresh) {
        // Show the last complete catalog immediately; stale data is replaced
        // through refreshGalleryItems and the local stream.
        final cached = await _local.loadCachedGalleryItems(allowExpired: true);
        if (cached.isNotEmpty) {
          return Success(
            cached.map((item) => item.toEntity()).toList(growable: false),
          );
        }
      }

      final remoteItems = await _remote.loadGallery(forceRefresh: forceRefresh);
      await _local.saveCachedGalleryItems(remoteItems);
      return Success(
        remoteItems.map((item) => item.toEntity()).toList(growable: false),
      );
    } catch (error) {
      try {
        final cached = await _local.loadCachedGalleryItems(allowExpired: true);
        if (cached.isNotEmpty) {
          return Success(
            cached.map((item) => item.toEntity()).toList(growable: false),
          );
        }
      } catch (_) {}
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<bool> isCacheStale() async {
    final preferences = await SharedPreferences.getInstance();
    final savedAtMs = preferences.getInt(
      'inspiration.cachedGalleryItems.savedAt.v4',
    );
    if (savedAtMs == null) return true;
    return DateTime.now().difference(
          DateTime.fromMillisecondsSinceEpoch(savedAtMs),
        ) >
        cacheStaleAfter;
  }

  @override
  Future<void> refreshGalleryItems({bool forceRefresh = false}) async {
    final existing = _refreshInFlight;
    if (existing != null) {
      await existing;
      return;
    }
    if (!forceRefresh && !await isCacheStale()) return;

    final refresh = _refreshRemoteGallery();
    _refreshInFlight = refresh;
    try {
      await refresh;
    } finally {
      if (identical(_refreshInFlight, refresh)) _refreshInFlight = null;
    }
  }

  Future<void> _refreshRemoteGallery() async {
    final remoteItems = await _remote.loadGallery(forceRefresh: true);
    await _local.saveCachedGalleryItems(remoteItems);
  }

  @override
  Future<Result<List<String>>> loadPreviewSlides({int limit = 12}) async {
    final result = await loadGallery();
    return result.when(
      success: (items) {
        final out = <String>{};
        for (final item in items) {
          if (out.length >= limit) break;
          final originalUri = item.galleryImageUrls
              .map((uri) => uri.trim())
              .firstWhere(
                (uri) => uri.isNotEmpty && !isFirestoreResizedThumbnailUri(uri),
                orElse: () => '',
              );
          if (originalUri.isNotEmpty) {
            out.add(originalUri);
            continue;
          }
          if (item.fallbackImageUrl.trim().isNotEmpty) {
            out.add(item.fallbackImageUrl.trim());
            continue;
          }
          if (item.imageUrl.trim().isNotEmpty) {
            out.add(item.imageUrl.trim());
          }
        }
        return Success(out.toList(growable: false));
      },
      failure: ResultFailure.new,
    );
  }

  @override
  Future<Result<InspirationCarouselPage>> loadCarouselPage({
    String cursor = '',
    int pageSize = 10,
    InspirationFeedSurface surface = InspirationFeedSurface.fabricator,
  }) async {
    if (cursor.isEmpty) {
      final cached = await _local.loadCachedCarouselPage(surface);
      if (cached != null) {
        if (DateTime.now().difference(cached.savedAt) >
            carouselCacheStaleAfter) {
          unawaited(_refreshCarouselPage(surface, pageSize));
        }
        return Success(_carouselPageFromCache(cached));
      }
    }
    try {
      final page = await _remote.loadCarouselPage(
        cursor: cursor,
        pageSize: pageSize,
        surface: surface,
      );
      if (cursor.isEmpty) {
        await _local.saveCachedCarouselPage(
          surface,
          items: page.items,
          totalCount: page.totalCount,
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        );
      }
      return Success(
        InspirationCarouselPage(
          items: page.items.map((item) => item.toEntity()).toList(),
          totalCount: page.totalCount,
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        ),
      );
    } catch (error) {
      return ResultFailure(_mapFailure(error));
    }
  }

  InspirationCarouselPage _carouselPageFromCache(
    CachedInspirationCarouselPage cached,
  ) => InspirationCarouselPage(
    items: cached.items.map((item) => item.toEntity()).toList(growable: false),
    totalCount: cached.totalCount,
    nextCursor: cached.nextCursor,
    hasMore: cached.hasMore,
  );

  Future<void> _refreshCarouselPage(
    InspirationFeedSurface surface,
    int pageSize,
  ) async {
    final existing = _carouselRefreshes[surface];
    if (existing != null) return existing;
    final refresh = () async {
      try {
        final page = await _remote.loadCarouselPage(
          pageSize: pageSize,
          surface: surface,
        );
        await _local.saveCachedCarouselPage(
          surface,
          items: page.items,
          totalCount: page.totalCount,
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        );
      } catch (_) {
        // A stale first page is still usable; the next request retries.
      }
    }();
    _carouselRefreshes[surface] = refresh;
    try {
      await refresh;
    } finally {
      if (identical(_carouselRefreshes[surface], refresh)) {
        _carouselRefreshes.remove(surface);
      }
    }
  }

  InspirationCarouselPage _carouselPageFromCache(
    CachedInspirationCarouselPage cached,
  ) => InspirationCarouselPage(
    items: cached.items.map((item) => item.toEntity()).toList(growable: false),
    totalCount: cached.totalCount,
    nextCursor: cached.nextCursor,
    hasMore: cached.hasMore,
  );

  Future<void> _refreshCarouselPage(
    InspirationFeedSurface surface,
    int pageSize,
  ) async {
    final existing = _carouselRefreshes[surface];
    if (existing != null) return existing;
    final refresh = () async {
      try {
        final page = await _remote.loadCarouselPage(
          pageSize: pageSize,
          surface: surface,
        );
        await _local.saveCachedCarouselPage(
          surface,
          items: page.items,
          totalCount: page.totalCount,
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        );
      } catch (_) {
        // A stale first page is still usable; the next request retries.
      }
    }();
    _carouselRefreshes[surface] = refresh;
    try {
      await refresh;
    } finally {
      if (identical(_carouselRefreshes[surface], refresh)) {
        _carouselRefreshes.remove(surface);
      }
    }
  }

  Failure _mapFailure(Object error) {
    if (error is FirebaseException) {
      if (error.code == 'permission-denied' ||
          error.code == 'unauthenticated') {
        return PermissionFailure(
          error.message ?? 'You do not have access to the inspiration gallery.',
        );
      }
      return PersistenceFailure(
        error.message ?? 'Failed to load inspiration gallery.',
      );
    }
    return UnknownFailure('Failed to load inspiration gallery.');
  }
}

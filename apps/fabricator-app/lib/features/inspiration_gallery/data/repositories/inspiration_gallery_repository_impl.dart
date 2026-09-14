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
import 'package:get_estimates_catalog/get_estimates_catalog.dart';

class InspirationGalleryRepositoryImpl implements InspirationGalleryRepository {
  InspirationGalleryRepositoryImpl(this._remote, this._local);

  static const Duration cacheStaleAfter = Duration(hours: 6);
  static const Duration carouselCacheStaleAfter = Duration(minutes: 5);

  final InspirationGalleryRemoteDataSource _remote;
  final InspirationGalleryLocalDataSource _local;
  final CatalogRevision _revision = CatalogRevision();
  Future<void> _revisionRefresh = Future<void>.value();
  Future<void>? _refreshInFlight;

  @override
  Stream<void> watchWithdrawals() => _local.watchWithdrawals();

  @override
  Stream<List<InspirationGalleryItem>> watchGalleryItems() =>
      Stream.multi((controller) {
        final items = _local.watchGalleryItems().listen(
          (items) => controller.add(
            items.map((item) => item.toEntity()).toList(growable: false),
          ),
          onError: controller.addError,
        );
        final changes = _revision.watch().listen((revision) {
          _revisionRefresh = _revisionRefresh
              .then((_) async {
                final pending = _refreshInFlight;
                if (pending != null) await pending;
                if (!await _revision.isApplied(revision)) {
                  await refreshGalleryItems(forceRefresh: true);
                }
              })
              .catchError((Object _) {});
        });
        controller.onCancel = () async {
          await items.cancel();
          await changes.cancel();
        };
      });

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

        final previewItems = await _remote.loadGalleryPreview();
        if (previewItems.isNotEmpty) {
          await _local.saveCachedGalleryItems(previewItems, isComplete: false);
          return Success(
            previewItems.map((item) => item.toEntity()).toList(growable: false),
          );
        }
      }

      final fetchedAt = DateTime.now();
      final revision = await _revision.read();
      final remoteItems = await _remote.loadGallery(forceRefresh: forceRefresh);
      await _local.saveCachedGalleryItems(remoteItems, fetchedAt: fetchedAt);
      if (remoteItems.isNotEmpty) await _revision.markApplied(revision);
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
    final savedAt = await _local.latestGalleryCachedAt();
    if (savedAt == null ||
        await _local.cachedGalleryItemCount() == 0 ||
        !await _local.isGalleryCacheComplete()) {
      return true;
    }
    return DateTime.now().difference(savedAt) > cacheStaleAfter ||
        await _revision.hasUnappliedRevision();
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
    final fetchedAt = DateTime.now();
    final revision = await _revision.read();
    final remoteItems = await _remote.loadGallery(forceRefresh: true);
    await _local.saveCachedGalleryItems(remoteItems, fetchedAt: fetchedAt);
    if (remoteItems.isNotEmpty) await _revision.markApplied(revision);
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
    CachedInspirationCarouselPage? fallback;
    if (cursor.isEmpty) {
      final cached = await _local.loadCachedCarouselPage(surface);
      if (cached != null && cached.items.isNotEmpty) {
        if (DateTime.now().difference(cached.savedAt) <=
            carouselCacheStaleAfter) {
          return Success(_carouselPageFromCache(cached));
        }
        fallback = cached;
      }
    }
    try {
      final page = await _remote
          .loadCarouselPage(
            cursor: cursor,
            pageSize: pageSize,
            surface: surface,
          )
          .timeout(const Duration(seconds: 15));
      if (cursor.isEmpty) {
        await _local.saveCachedCarouselPage(
          surface,
          items: page.items,
          totalCount: page.totalCount,
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        );
      }
      final visibleItems = await _local.excludeWithdrawn(page.items);
      return Success(
        InspirationCarouselPage(
          items: visibleItems.map((item) => item.toEntity()).toList(),
          totalCount:
              (page.totalCount - (page.items.length - visibleItems.length))
                  .clamp(0, page.totalCount),
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        ),
      );
    } catch (error) {
      if (fallback != null) return Success(_carouselPageFromCache(fallback));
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

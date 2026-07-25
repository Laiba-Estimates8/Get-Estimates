import 'package:app/core/errors/failures.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_datasource.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class InspirationGalleryRepositoryImpl implements InspirationGalleryRepository {
  InspirationGalleryRepositoryImpl(this._remote, this._local);

  final InspirationGalleryRemoteDataSource _remote;
  final InspirationGalleryLocalDataSource _local;

  @override
  Future<Result<List<InspirationGalleryItem>>> loadGallery({
    bool forceRefresh = false,
  }) async {
    try {
      if (!forceRefresh) {
        final cached = await _local.loadCachedGalleryItems();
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

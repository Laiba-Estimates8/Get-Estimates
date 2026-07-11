import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';

abstract class InspirationGalleryCatalogRepository {
  Stream<List<InspirationGalleryItem>> watchGalleryItems();

  Future<List<InspirationGalleryItem>> getCachedGalleryItems();

  Future<void> refreshGalleryItems({bool forceRefresh = false});

  Future<bool> isCacheStale();

  Future<InspirationGalleryItem?> findCachedItemById(String localId);

  Future<InspirationGalleryItem?> findCachedItemByProductId(String productId);

  Future<Map<String, dynamic>?> findCachedSourcePayloadByDesignId(
    String designId,
  );

  Future<Map<String, dynamic>?> findCachedSourcePayloadByProductId(
    String productId,
  );
}

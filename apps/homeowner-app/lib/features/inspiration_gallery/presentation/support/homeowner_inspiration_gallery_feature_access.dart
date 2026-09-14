import 'package:app/core/persistence/homeowner_offline_bootstrap.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_catalog_repository_impl.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_catalog_repository.dart';

class HomeownerInspirationGalleryFeatureAccess {
  HomeownerInspirationGalleryFeatureAccess._();

  static final InspirationGalleryCatalogRepositoryImpl _catalogRepository =
      InspirationGalleryCatalogRepositoryImpl(
        localDatasource: InspirationGalleryLocalDatasource(
          HomeownerOfflineBootstrap.instance.galleryDatabase,
        ),
      );

  static InspirationGalleryCatalogRepository get catalogRepository =>
      _catalogRepository;

  static Stream<List<InspirationGalleryItem>> watchGalleryItems() =>
      _catalogRepository.watchGalleryItems();

  static Future<List<InspirationGalleryItem>> getCachedGalleryItems() =>
      _catalogRepository.getCachedGalleryItems();

  static Future<void> refreshGalleryItems({bool forceRefresh = false}) =>
      _catalogRepository.refreshGalleryItems(forceRefresh: forceRefresh);

  static Future<bool> isCacheStale() => _catalogRepository.isCacheStale();

  static Future<InspirationGalleryItem?> findCachedItemById(String localId) =>
      _catalogRepository.findCachedItemById(localId);

  static Future<InspirationGalleryItem?> findCachedItemByProductId(
    String productId,
  ) => _catalogRepository.findCachedItemByProductId(productId);

  static Future<Map<String, dynamic>?> findCachedSourcePayloadByDesignId(
    String designId,
  ) => _catalogRepository.findCachedSourcePayloadByDesignId(designId);

  static Future<Map<String, dynamic>?> findCachedSourcePayloadByProductId(
    String productId,
  ) => _catalogRepository.findCachedSourcePayloadByProductId(productId);
}

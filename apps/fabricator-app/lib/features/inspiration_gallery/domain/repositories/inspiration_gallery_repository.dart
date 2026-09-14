import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_carousel_page.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';

abstract class InspirationGalleryRepository {
  Stream<void> watchWithdrawals();
  Stream<List<InspirationGalleryItem>> watchGalleryItems();

  Future<Result<List<InspirationGalleryItem>>> loadGallery({
    bool forceRefresh = false,
  });

  Future<void> refreshGalleryItems({bool forceRefresh = false});

  Future<bool> isCacheStale();

  Future<Result<List<String>>> loadPreviewSlides({int limit = 12});

  Future<Result<InspirationCarouselPage>> loadCarouselPage({
    String cursor = '',
    int pageSize = 10,
    InspirationFeedSurface surface = InspirationFeedSurface.fabricator,
  });
}

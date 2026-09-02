import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_carousel_page.dart';
<<<<<<< HEAD
=======
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

abstract class InspirationGalleryRepository {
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
<<<<<<< HEAD
=======
    InspirationFeedSurface surface = InspirationFeedSurface.fabricator,
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
  });
}

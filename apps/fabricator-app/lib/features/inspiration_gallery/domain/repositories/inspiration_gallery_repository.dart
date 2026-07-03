import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';

abstract class InspirationGalleryRepository {
  Future<Result<List<InspirationGalleryItem>>> loadGallery({
    bool forceRefresh = false,
  });

  Future<Result<List<String>>> loadPreviewSlides({int limit = 12});
}

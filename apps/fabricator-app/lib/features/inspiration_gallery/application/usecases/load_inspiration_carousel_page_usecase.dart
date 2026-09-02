import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_carousel_page.dart';
<<<<<<< HEAD
=======
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';

class LoadInspirationCarouselPageUseCase {
  const LoadInspirationCarouselPageUseCase(this._repository);

  final InspirationGalleryRepository _repository;

  Future<Result<InspirationCarouselPage>> call({
    String cursor = '',
    int pageSize = 10,
<<<<<<< HEAD
  }) => _repository.loadCarouselPage(cursor: cursor, pageSize: pageSize);
=======
    InspirationFeedSurface surface = InspirationFeedSurface.fabricator,
  }) => _repository.loadCarouselPage(
    cursor: cursor,
    pageSize: pageSize,
    surface: surface,
  );
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
}

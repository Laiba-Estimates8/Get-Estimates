import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_carousel_page.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';

class LoadInspirationCarouselPageUseCase {
  const LoadInspirationCarouselPageUseCase(this._repository);

  final InspirationGalleryRepository _repository;
  Stream<void> watchWithdrawals() => _repository.watchWithdrawals();

  Future<Result<InspirationCarouselPage>> call({
    String cursor = '',
    int pageSize = 10,
    InspirationFeedSurface surface = InspirationFeedSurface.fabricator,
  }) => _repository.loadCarouselPage(
    cursor: cursor,
    pageSize: pageSize,
    surface: surface,
  );
}

import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_carousel_page.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';

class LoadInspirationCarouselPageUseCase {
  const LoadInspirationCarouselPageUseCase(this._repository);

  final InspirationGalleryRepository _repository;

  Future<Result<InspirationCarouselPage>> call({
    String cursor = '',
    int pageSize = 10,
  }) => _repository.loadCarouselPage(cursor: cursor, pageSize: pageSize);
}

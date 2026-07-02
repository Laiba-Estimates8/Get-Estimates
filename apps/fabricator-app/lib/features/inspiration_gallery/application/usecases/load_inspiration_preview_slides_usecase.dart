import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';

class LoadInspirationPreviewSlidesUseCase {
  const LoadInspirationPreviewSlidesUseCase(this._repository);

  final InspirationGalleryRepository _repository;

  Future<Result<List<String>>> call({int limit = 12}) {
    return _repository.loadPreviewSlides(limit: limit);
  }
}

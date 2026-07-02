import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';

class LoadInspirationGalleryUseCase {
  const LoadInspirationGalleryUseCase(this._repository);

  final InspirationGalleryRepository _repository;

  Future<Result<List<InspirationGalleryItem>>> call({
    bool forceRefresh = false,
  }) {
    return _repository.loadGallery(forceRefresh: forceRefresh);
  }
}

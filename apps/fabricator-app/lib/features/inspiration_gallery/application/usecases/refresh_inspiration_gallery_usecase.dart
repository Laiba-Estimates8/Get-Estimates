import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';

class RefreshInspirationGalleryUseCase {
  const RefreshInspirationGalleryUseCase(this._repository);

  final InspirationGalleryRepository _repository;

  Future<void> call({bool forceRefresh = false}) =>
      _repository.refreshGalleryItems(forceRefresh: forceRefresh);
}

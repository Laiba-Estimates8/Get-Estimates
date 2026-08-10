import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';

class WatchInspirationGalleryUseCase {
  const WatchInspirationGalleryUseCase(this._repository);

  final InspirationGalleryRepository _repository;

  Stream<List<InspirationGalleryItem>> call() =>
      _repository.watchGalleryItems();
}

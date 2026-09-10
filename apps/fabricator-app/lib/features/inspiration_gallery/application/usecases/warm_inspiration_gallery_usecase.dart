import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';

class WarmInspirationGalleryUseCase {
  const WarmInspirationGalleryUseCase(this._repository);

  final InspirationGalleryRepository _repository;

  Future<void> call() async {
    try {
      await _repository.loadGallery();
    } catch (_) {
      // Dashboard warm-up is best effort; Gallery owns visible error handling.
    }

    try {
      await _repository.refreshGalleryItems();
    } catch (_) {
      // Keep dashboard startup independent from background catalog refreshes.
    }
  }
}

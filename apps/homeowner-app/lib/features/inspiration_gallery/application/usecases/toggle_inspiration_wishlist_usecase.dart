import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_wishlist_repository.dart';

class ToggleInspirationWishlistUseCase {
  ToggleInspirationWishlistUseCase(this._repository);

  final InspirationWishlistRepository _repository;

  void call({
    required String designId,
    required String title,
    String previewImageUrl = '',
    String? productId,
  }) {
    _repository.toggle(
      designId: designId,
      title: title,
      previewImageUrl: previewImageUrl,
      productId: productId,
    );
  }
}

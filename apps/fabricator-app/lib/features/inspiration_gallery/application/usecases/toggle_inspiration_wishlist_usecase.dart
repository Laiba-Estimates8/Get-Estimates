import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_wishlist_repository.dart';

class ToggleInspirationWishlistUseCase {
  const ToggleInspirationWishlistUseCase(this._repository);

  final InspirationWishlistRepository _repository;

  Future<Result<InspirationWishlistState>> call({
    required String designId,
    required String title,
  }) {
    return _repository.toggleWishlist(designId: designId, title: title);
  }
}

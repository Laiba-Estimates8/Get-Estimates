import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_wishlist_repository.dart';

class WatchInspirationWishlistUseCase {
  const WatchInspirationWishlistUseCase(this._repository);

  final InspirationWishlistRepository _repository;

  Stream<InspirationWishlistState> call() {
    return _repository.watchWishlist();
  }
}

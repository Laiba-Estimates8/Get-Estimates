import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';

abstract class InspirationWishlistRepository {
  Future<InspirationWishlistState> loadWishlist();

  Stream<InspirationWishlistState> watchWishlist();

  Future<Result<InspirationWishlistState>> toggleWishlist({
    required String designId,
    required String title,
  });
}

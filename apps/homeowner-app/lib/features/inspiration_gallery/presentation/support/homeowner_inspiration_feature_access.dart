import 'package:app/core/home_owner/design_wishlist.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_wishlist_repository_impl.dart';

class HomeownerInspirationFeatureAccess {
  HomeownerInspirationFeatureAccess._();

  static final InspirationWishlistRepositoryImpl _wishlistRepository =
      InspirationWishlistRepositoryImpl(DesignWishlist.instance);

  static final ToggleInspirationWishlistUseCase toggleWishlist =
      ToggleInspirationWishlistUseCase(_wishlistRepository);
}

import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_wishlist_repository_impl.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';

class HomeownerInspirationFeatureAccess {
  HomeownerInspirationFeatureAccess._();

  static final InspirationWishlistRepositoryImpl _wishlistRepository =
      InspirationWishlistRepositoryImpl(DesignWishlist.instance);

  static final ToggleInspirationWishlistUseCase toggleWishlist =
      ToggleInspirationWishlistUseCase(_wishlistRepository);
}

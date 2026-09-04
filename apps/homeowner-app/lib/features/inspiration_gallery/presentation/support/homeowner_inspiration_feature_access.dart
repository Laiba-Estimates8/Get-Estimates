import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_wishlist_repository_impl.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';
import '../../application/usecases/load_carousel_product_usecase.dart';
import '../../data/repositories/carousel_product_repository_impl.dart';
import '../cubit/carousel_product_cubit.dart';

class HomeownerInspirationFeatureAccess {
  HomeownerInspirationFeatureAccess._();

  static CarouselProductCubit createCarouselProductCubit() => CarouselProductCubit(
    LoadCarouselProductUseCase(CarouselProductRepositoryImpl()),
  );

  static final InspirationWishlistRepositoryImpl _wishlistRepository =
      InspirationWishlistRepositoryImpl(DesignWishlist.instance);

  static final ToggleInspirationWishlistUseCase toggleWishlist =
      ToggleInspirationWishlistUseCase(_wishlistRepository);
}

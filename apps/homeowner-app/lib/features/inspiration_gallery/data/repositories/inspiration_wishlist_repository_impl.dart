import 'package:app/features/inspiration_gallery/domain/entities/inspiration_saved_design.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_wishlist_repository.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';

class InspirationWishlistRepositoryImpl
    implements InspirationWishlistRepository {
  InspirationWishlistRepositoryImpl(this._wishlist);

  final DesignWishlist _wishlist;

  @override
  List<InspirationSavedDesign> get savedDesigns => _wishlist
      .savedDesignsListenable
      .value
      .entries
      .map(
        (entry) => InspirationSavedDesign(
          designId: entry.key,
          title: entry.value.title,
          previewImageUrl: entry.value.previewImageUrl,
          productId: entry.value.productId,
        ),
      )
      .toList(growable: false);

  @override
  void toggle({
    required String designId,
    required String title,
    String previewImageUrl = '',
    String? productId,
  }) {
    _wishlist.toggle(
      designId: designId,
      title: title,
      previewImageUrl: previewImageUrl,
      productId: productId,
    );
  }
}

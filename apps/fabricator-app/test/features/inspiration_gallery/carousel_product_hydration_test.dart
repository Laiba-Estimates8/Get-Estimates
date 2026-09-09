import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_selection_action_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_carousel_product_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/data/repositories/carousel_product_repository_impl.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_wishlist_repository.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_product_details_cubit.dart';

class _Wishlist extends InspirationWishlistRepository {
  String? savedId;
  @override
  Future<InspirationWishlistState> loadWishlist() async =>
      const InspirationWishlistState();
  @override
  Stream<InspirationWishlistState> watchWishlist() => const Stream.empty();
  @override
  Future<Result<InspirationWishlistState>> toggleWishlist({
    required String designId,
    required String title,
  }) async {
    savedId = designId;
    return const Success(InspirationWishlistState());
  }
}

void main() {
  final thumbnail =
      'https://firebasestorage.googleapis.com/v0/b/get-estimates-pk.firebasestorage.app/o/carousel_thumbnails%2Fv1%2F${'a' * 64}.webp?alt=media';
  InspirationProductDetailsRoutePayload payload() =>
      InspirationProductDetailsRoutePayload(
        designId: 'gallery_real',
        title: 'Thumbnail title',
        previewImageUrl: thumbnail,
        hideProductActions: true,
      );
  InspirationProductDetailsCubit create(
    _Wishlist wishlist,
    CarouselDocumentReader reader,
  ) => InspirationProductDetailsCubit(
    const BuildInspirationProductDetailsUseCase(),
    const BuildInspirationProductSelectionActionUseCase(),
    WatchInspirationWishlistUseCase(wishlist),
    ToggleInspirationWishlistUseCase(wishlist),
    loadCarouselProduct: LoadCarouselProductUseCase(
      CarouselProductRepositoryImpl(read: reader),
    ),
  );

  test(
    'shared product ID loads current product data without a preview image',
    () async {
      final cubit = create(_Wishlist(), (collection, id) async {
        expect(collection, 'products');
        expect(id, 'p1');
        return {
          'title': 'Current product',
          'imageUrl': 'https://example.com/a.jpg',
        };
      });
      await cubit.initialize(
        const InspirationProductDetailsRoutePayload(
          designId: 'product_p1',
          title: 'Shared title',
          hideProductActions: true,
        ),
      );
      expect(cubit.state.details?.title, 'Current product');
      expect(cubit.state.productLoadFailed, isFalse);
      await cubit.close();
    },
  );

  test(
    'both-role detail flow starts with thumbnail then shows source and saves real identity',
    () async {
      final doc = Completer<Map<String, dynamic>?>();
      final wishlist = _Wishlist();
      final cubit = create(wishlist, (_, _) => doc.future);
      final load = cubit.initialize(payload());
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.loadingProduct, isTrue);
      expect(cubit.state.details?.previewImageUrl, thumbnail);
      await cubit.toggleWishlist();
      expect(wishlist.savedId, isNull);
      doc.complete({
        'title': 'Original title',
        'description': 'Full description',
        'descriptionHtml': '<h2>Real heading</h2>',
        'originalImageUrl': 'https://example.com/original.jpg',
      });
      await load;
      expect(cubit.state.loadingProduct, isFalse);
      expect(cubit.state.details?.designId, 'real');
      expect(cubit.state.details?.description, 'Full description');
      expect(cubit.state.details?.galleryImageUrls, [
        'https://example.com/original.jpg',
      ]);
      expect(cubit.state.details?.hideActionButtons, isTrue);
      await cubit.toggleWishlist();
      expect(wishlist.savedId, 'real');
      await cubit.close();
    },
  );

  test(
    'failed source is retryable instead of becoming an empty product',
    () async {
      var fail = true;
      final cubit = create(
        _Wishlist(),
        (_, _) async =>
            fail ? null : {'imageUrl': 'https://example.com/original.jpg'},
      );
      await cubit.initialize(payload());
      expect(cubit.state.productLoadFailed, isTrue);
      fail = false;
      await cubit.retryProduct();
      expect(cubit.state.productLoadFailed, isFalse);
      expect(cubit.state.details?.designId, 'real');
      await cubit.close();
    },
  );

  test('closing while source loads does not emit after disposal', () async {
    final doc = Completer<Map<String, dynamic>?>();
    final cubit = create(_Wishlist(), (_, _) => doc.future);
    final load = cubit.initialize(payload());
    await Future<void>.delayed(Duration.zero);
    await cubit.close();
    doc.complete({'imageUrl': 'https://example.com/original.jpg'});
    await load;
    expect(cubit.isClosed, isTrue);
  });
  test(
    'published Designer library identity loads the canonical product',
    () async {
      final cubit = create(_Wishlist(), (collection, id) async {
        expect(collection, 'inspiration_gallery');
        expect(id, 'published-design');
        return {
          'imageUrl': 'https://example.com/original.jpg',
          'description': 'Current published description',
        };
      });
      await cubit.initialize(
        const InspirationProductDetailsRoutePayload(
          designId: 'gallery_published-design',
          title: 'Library title',
        ),
      );
      expect(cubit.state.details?.designId, 'published-design');
      expect(cubit.state.details?.description, 'Current published description');
      expect(cubit.state.productLoadFailed, isFalse);
      await cubit.close();
    },
  );
}

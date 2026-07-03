import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_route_context_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_view_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_route_args_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockLoadInspirationGalleryUseCase extends Mock
    implements LoadInspirationGalleryUseCase {}

class _MockWatchInspirationWishlistUseCase extends Mock
    implements WatchInspirationWishlistUseCase {}

class _MockToggleInspirationWishlistUseCase extends Mock
    implements ToggleInspirationWishlistUseCase {}

void main() {
  late _MockLoadInspirationGalleryUseCase loadGallery;
  late _MockWatchInspirationWishlistUseCase watchWishlist;
  late _MockToggleInspirationWishlistUseCase toggleWishlist;

  setUp(() {
    loadGallery = _MockLoadInspirationGalleryUseCase();
    watchWishlist = _MockWatchInspirationWishlistUseCase();
    toggleWishlist = _MockToggleInspirationWishlistUseCase();
  });

  test('initialize loads a route-scoped gallery view through the cubit', () async {
    when(() => watchWishlist()).thenAnswer(
      (_) => Stream.value(
        const InspirationWishlistState(savedDesigns: {'window-upvc': 'Saved'}),
      ),
    );
    when(() => loadGallery()).thenAnswer(
      (_) async => const Success([
        InspirationGalleryItem(
          id: 'window-upvc',
          title: 'UPVC Sliding Window',
          tag: 'UPVC',
          allTags: ['UPVC', 'window_type:sliding_window'],
          displayTags: ['UPVC'],
          description: 'A',
          category: 'Windows',
          categoryId: 'windows',
          subCategory: 'Sliding',
          subCategoryId: 'sliding_window',
          imageUrl: 'https://example.com/window.jpg',
        ),
        InspirationGalleryItem(
          id: 'gate',
          title: 'Gate',
          tag: 'Metal',
          allTags: ['Metal'],
          displayTags: ['Metal'],
          description: 'B',
          category: 'Doors & Gates',
          categoryId: 'doors_gate',
          subCategory: 'Main Gate',
          subCategoryId: 'main_gate',
          imageUrl: 'https://example.com/gate.jpg',
        ),
      ]),
    );

    final cubit = InspirationGalleryCubit(
      const BuildInspirationGalleryRouteContextUseCase(),
      const BuildInspirationGalleryViewUseCase(),
      const BuildInspirationProductDetailsRouteArgsUseCase(),
      loadGallery,
      watchWishlist,
      toggleWishlist,
    );

    await cubit.initialize(
      const InspirationGalleryRoutePayload(
        flowKind: 'windowEstimate',
        materialType: 'UPVC',
        windowTypeId: 'sliding_window',
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.filters.categoryId, 'windows');
    expect(cubit.state.displayFilters, equals(['Metal', 'UPVC']));
    expect(
      cubit.state.visibleItems.map((item) => item.id),
      equals(['window-upvc']),
    );
    expect(cubit.state.wishlist.isSaved('window-upvc'), isTrue);

    await cubit.close();
  });
}

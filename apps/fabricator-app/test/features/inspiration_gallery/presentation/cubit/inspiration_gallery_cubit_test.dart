import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_route_context_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_view_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_route_args_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/refresh_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'dart:async';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_gallery_usecase.dart';

class _MockWatchGallery extends Mock
    implements WatchInspirationGalleryUseCase {}

class _MockLoadInspirationGalleryUseCase extends Mock
    implements LoadInspirationGalleryUseCase {}

class _MockWatchInspirationWishlistUseCase extends Mock
    implements WatchInspirationWishlistUseCase {}

class _MockToggleInspirationWishlistUseCase extends Mock
    implements ToggleInspirationWishlistUseCase {}

class _MockRefreshInspirationGalleryUseCase extends Mock
    implements RefreshInspirationGalleryUseCase {}

void main() {
  late _MockLoadInspirationGalleryUseCase loadGallery;
  late _MockWatchInspirationWishlistUseCase watchWishlist;
  late _MockToggleInspirationWishlistUseCase toggleWishlist;

  setUp(() {
    loadGallery = _MockLoadInspirationGalleryUseCase();
    watchWishlist = _MockWatchInspirationWishlistUseCase();
    toggleWishlist = _MockToggleInspirationWishlistUseCase();
  });

  test('empty catalog update clears previously displayed items', () async {
    final updates = StreamController<List<InspirationGalleryItem>>();
    final watch = _MockWatchGallery();
    when(() => watch()).thenAnswer((_) => updates.stream);
    when(() => watchWishlist()).thenAnswer((_) => const Stream.empty());
    when(() => loadGallery()).thenAnswer(
      (_) async => const Success([
        InspirationGalleryItem(
          id: 'gate',
          title: 'Gate',
          tag: '',
          allTags: [],
          displayTags: [],
          description: '',
          category: 'Main Gates',
          categoryId: 'main_gate',
          subCategory: '',
          subCategoryId: '',
          imageUrl: 'https://example.com/a.jpg',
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
      watchGallery: watch,
    );
    await cubit.initialize(const InspirationGalleryRoutePayload());
    expect(cubit.state.items, hasLength(1));
    updates.add([]);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.items, isEmpty);
    expect(cubit.state.visibleItems, isEmpty);
    await cubit.close();
    await updates.close();
  });

  test(
    'initialize loads a route-scoped gallery view through the cubit',
    () async {
      when(() => watchWishlist()).thenAnswer(
        (_) => Stream.value(
          const InspirationWishlistState(
            savedDesigns: {'window-upvc': 'Saved'},
          ),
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
    },
  );

  test('clothing wardrobe preset uses the direct category contract', () async {
    when(
      () => watchWishlist(),
    ).thenAnswer((_) => Stream.value(const InspirationWishlistState()));
    when(() => loadGallery()).thenAnswer(
      (_) async => const Success([
        InspirationGalleryItem(
          id: 'clothing',
          title: 'Clothing Wardrobe',
          tag: 'Clothing Wardrobe',
          allTags: ['home_category:clothing_wardrobe'],
          displayTags: ['Clothing Wardrobe'],
          description: 'A',
          category: 'Clothing Wardrobe',
          categoryId: 'clothing_wardrobe',
          subCategory: '',
          subCategoryId: '',
          imageUrl: 'https://example.com/clothing.jpg',
        ),
        InspirationGalleryItem(
          id: 'panels',
          title: 'Wardrobe Panels',
          tag: 'Wardrobe Panels',
          allTags: ['home_category:wardrobe_panels'],
          displayTags: ['Wardrobe Panels'],
          description: 'B',
          category: 'Wardrobe Panels',
          categoryId: 'wardrobe_panels',
          subCategory: '',
          subCategoryId: '',
          imageUrl: 'https://example.com/panels.jpg',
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
      const InspirationGalleryRoutePayload(flowKind: 'clothingWardrobe'),
    );
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.filters.categoryId, 'clothing_wardrobe');
    expect(cubit.state.visibleItems.map((item) => item.id), ['clothing']);

    await cubit.close();
  });

  test('available tag filters are scoped to the selected category', () async {
    when(
      () => watchWishlist(),
    ).thenAnswer((_) => Stream.value(const InspirationWishlistState()));
    when(() => loadGallery()).thenAnswer(
      (_) async => const Success([
        InspirationGalleryItem(
          id: 'legacy-main-gate',
          title: 'Legacy Main Gate',
          tag: 'Custom Matte',
          allTags: ['Custom Matte'],
          displayTags: ['Custom Matte'],
          description: 'A',
          category: 'Doors & Gate',
          categoryId: 'doors_gate',
          subCategory: 'Main Gate',
          subCategoryId: 'main_gate',
          imageUrl: 'https://example.com/gate.jpg',
        ),
        InspirationGalleryItem(
          id: 'kitchen',
          title: 'Kitchen Cabinets',
          tag: 'Pantry',
          allTags: ['home_category:kitchen_cabinets', 'Pantry'],
          displayTags: ['Pantry'],
          description: 'B',
          category: 'Kitchen Cabinets',
          categoryId: 'kitchen_cabinets',
          subCategory: '',
          subCategoryId: '',
          imageUrl: 'https://example.com/kitchen.jpg',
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

    await cubit.initialize(const InspirationGalleryRoutePayload());
    await Future<void>.delayed(Duration.zero);

    expect(cubit.availableTagsForScope(), isEmpty);

    final gateTags = cubit.availableTagsForScope(categoryId: 'main_gate');
    expect(gateTags, containsAll(['Modern Gate', 'Laser Cut', 'Custom Matte']));
    expect(gateTags, isNot(contains('Kitchen Cabinets')));
    expect(gateTags, isNot(contains('Pantry')));

    final kitchenTags = cubit.availableTagsForScope(
      categoryId: 'kitchen_cabinets',
    );
    expect(kitchenTags, containsAll(['Kitchen Cabinets', 'Pantry']));
    expect(kitchenTags, isNot(contains('Modern Gate')));

    await cubit.close();
  });

  test('manual refresh requests a forced catalog refresh', () async {
    final refreshGallery = _MockRefreshInspirationGalleryUseCase();
    when(() => refreshGallery(forceRefresh: true)).thenAnswer((_) async {});

    final cubit = InspirationGalleryCubit(
      const BuildInspirationGalleryRouteContextUseCase(),
      const BuildInspirationGalleryViewUseCase(),
      const BuildInspirationProductDetailsRouteArgsUseCase(),
      loadGallery,
      watchWishlist,
      toggleWishlist,
      refreshGallery: refreshGallery,
    );

    await cubit.refresh();

    verify(() => refreshGallery(forceRefresh: true)).called(1);
    await cubit.close();
  });
}

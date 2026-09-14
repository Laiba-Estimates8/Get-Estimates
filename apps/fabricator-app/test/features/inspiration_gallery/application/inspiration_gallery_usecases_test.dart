import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_view_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_route_args_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_selection_action_usecase.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_product_details.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BuildInspirationGalleryViewUseCase', () {
    test(
      'architecture cannot enter general gallery through search or filters',
      () {
        const architecture = InspirationGalleryItem(
          id: 'architecture',
          title: 'Architecture',
          tag: '',
          allTags: ['exterior_plot:5_marla'],
          displayTags: [],
          description: '',
          category: 'Architecture',
          categoryId: 'architecture',
          subCategory: '',
          subCategoryId: '5_marla',
          imageUrl: 'https://example.com/architecture.jpg',
        );
        const useCase = BuildInspirationGalleryViewUseCase();
        for (final filters in [
          const InspirationGalleryFilters(),
          const InspirationGalleryFilters(searchQuery: 'Architecture'),
          const InspirationGalleryFilters(categoryId: 'architecture'),
        ]) {
          expect(
            useCase(
              items: [architecture],
              availableFilters: ['All'],
              filters: filters,
              routeContext: const InspirationGalleryRouteContext(),
            ).visibleItems,
            isEmpty,
          );
        }
        expect(
          useCase(
            items: [architecture],
            availableFilters: ['All'],
            filters: const InspirationGalleryFilters(),
            routeContext: const InspirationGalleryRouteContext(
              flowKind: 'exteriorPlotAll',
            ),
          ).visibleItems,
          [architecture],
        );
      },
    );
    test(
      'applies route-aware window filtering and hides All off direct entry',
      () {
        const useCase = BuildInspirationGalleryViewUseCase();
        final items = [
          const InspirationGalleryItem(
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
          const InspirationGalleryItem(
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
        ];

        final result = useCase(
          items: items,
          availableFilters: const ['All', 'Metal', 'UPVC'],
          filters: const InspirationGalleryFilters(),
          routeContext: const InspirationGalleryRouteContext(
            flowKind: 'windowEstimate',
            windowMaterialType: 'UPVC',
            windowTypeId: 'sliding_window',
          ),
        );

        expect(result.isDirectFromHomeGallery, isFalse);
        expect(result.displayFilters, equals(['Metal', 'UPVC']));
        expect(
          result.visibleItems.map((item) => item.id),
          equals(['window-upvc']),
        );
      },
    );

    test('direct category routes include new records and legacy records', () {
      const useCase = BuildInspirationGalleryViewUseCase();
      const items = [
        InspirationGalleryItem(
          id: 'direct-main-gate',
          title: 'Direct Main Gate',
          tag: 'Main Gate',
          allTags: ['home_category:main_gate'],
          displayTags: ['Main Gate'],
          description: 'A',
          category: 'Main Gates',
          categoryId: 'main_gate',
          subCategory: '',
          subCategoryId: '',
          imageUrl: 'https://example.com/direct.jpg',
        ),
        InspirationGalleryItem(
          id: 'legacy-main-gate',
          title: 'Legacy Main Gate',
          tag: 'Main Gate',
          allTags: ['Main Gate'],
          displayTags: ['Main Gate'],
          description: 'B',
          category: 'Doors & Gate',
          categoryId: 'doors_gate',
          subCategory: 'Main Gate',
          subCategoryId: 'main_gate',
          imageUrl: 'https://example.com/legacy.jpg',
        ),
        InspirationGalleryItem(
          id: 'entrance-door',
          title: 'Entrance Door',
          tag: 'Entrance Door',
          allTags: ['home_category:entrance_door'],
          displayTags: ['Entrance Door'],
          description: 'C',
          category: 'Entrance Doors',
          categoryId: 'entrance_door',
          subCategory: '',
          subCategoryId: '',
          imageUrl: 'https://example.com/door.jpg',
        ),
      ];

      final result = useCase(
        items: items,
        availableFilters: const ['All', 'Main Gate'],
        filters: const InspirationGalleryFilters(),
        routeContext: const InspirationGalleryRouteContext(
          flowKind: 'mainGate',
        ),
      );

      expect(
        result.visibleItems.map((item) => item.id),
        equals(['direct-main-gate', 'legacy-main-gate']),
      );
    });

    test('direct wardrobe categories do not leak into each other', () {
      const useCase = BuildInspirationGalleryViewUseCase();
      const items = [
        InspirationGalleryItem(
          id: 'kitchen',
          title: 'Kitchen',
          tag: 'Kitchen Cabinets',
          allTags: ['home_category:kitchen_cabinets'],
          displayTags: ['Kitchen Cabinets'],
          description: 'A',
          category: 'Kitchen Cabinets',
          categoryId: 'kitchen_cabinets',
          subCategory: '',
          subCategoryId: '',
          imageUrl: 'https://example.com/kitchen.jpg',
        ),
        InspirationGalleryItem(
          id: 'clothing',
          title: 'Clothing',
          tag: 'Clothing Wardrobe',
          allTags: ['home_category:clothing_wardrobe'],
          displayTags: ['Clothing Wardrobe'],
          description: 'B',
          category: 'Clothing Wardrobe',
          categoryId: 'clothing_wardrobe',
          subCategory: '',
          subCategoryId: '',
          imageUrl: 'https://example.com/clothing.jpg',
        ),
        InspirationGalleryItem(
          id: 'panels',
          title: 'Panels',
          tag: 'Wardrobe Panels',
          allTags: ['home_category:wardrobe_panels'],
          displayTags: ['Wardrobe Panels'],
          description: 'C',
          category: 'Wardrobe Panels',
          categoryId: 'wardrobe_panels',
          subCategory: '',
          subCategoryId: '',
          imageUrl: 'https://example.com/panels.jpg',
        ),
      ];

      final result = useCase(
        items: items,
        availableFilters: const ['All'],
        filters: const InspirationGalleryFilters(),
        routeContext: const InspirationGalleryRouteContext(
          flowKind: 'clothingWardrobe',
        ),
      );

      expect(result.visibleItems.map((item) => item.id), equals(['clothing']));
    });

    test(
      'Wardrobe Panels category filter includes direct and aluminum-panel records',
      () {
        const useCase = BuildInspirationGalleryViewUseCase();
        final result = useCase(
          items: [
            InspirationGalleryItem(
              id: 'direct-panels',
              title: 'Direct Wardrobe Panels',
              tag: 'Wardrobe Panels',
              allTags: const ['home_category:wardrobe_panels'],
              displayTags: const ['Wardrobe Panels'],
              description: '',
              category: 'Wardrobe Panels',
              categoryId: 'wardrobe_panels',
              subCategory: '',
              subCategoryId: '',
              imageUrl: 'https://example.com/direct-panels.jpg',
            ),
            InspirationGalleryItem(
              id: 'legacy-aluminum-panel',
              title: 'Legacy Aluminum Wardrobe Panel',
              tag: 'Wardrobe Panels',
              allTags: const ['home_category:wardrobe_panels'],
              displayTags: const ['Wardrobe Panels'],
              description: '',
              category: 'Wardrobe Panels',
              categoryId: 'aluminum_panel',
              subCategory: '',
              subCategoryId: '',
              imageUrl: 'https://example.com/legacy-panel.jpg',
            ),
            InspirationGalleryItem(
              id: 'clothing',
              title: 'Clothing Wardrobe',
              tag: 'Clothing Wardrobe',
              allTags: const ['home_category:clothing_wardrobe'],
              displayTags: const ['Clothing Wardrobe'],
              description: '',
              category: 'Clothing Wardrobe',
              categoryId: 'clothing_wardrobe',
              subCategory: '',
              subCategoryId: '',
              imageUrl: 'https://example.com/clothing.jpg',
            ),
          ],
          availableFilters: const ['All', 'Wardrobe Panels'],
          filters: const InspirationGalleryFilters(
            categoryId: 'wardrobe_panels',
          ),
          routeContext: const InspirationGalleryRouteContext(),
        );

        expect(
          result.visibleItems.map((item) => item.id),
          equals(['direct-panels', 'legacy-aluminum-panel']),
        );
      },
    );

    test('architecture filters use exterior plot tags', () {
      const useCase = BuildInspirationGalleryViewUseCase();
      const items = [
        InspirationGalleryItem(
          id: 'five-marla',
          title: 'Five Marla',
          tag: 'Architecture',
          allTags: ['exterior_plot:5_marla'],
          displayTags: ['Architecture'],
          description: 'A',
          category: 'Architecture',
          categoryId: 'architecture',
          subCategory: '5 Marla',
          subCategoryId: '5_marla',
          imageUrl: 'https://example.com/five.jpg',
        ),
        InspirationGalleryItem(
          id: 'ten-marla',
          title: 'Ten Marla',
          tag: 'Architecture',
          allTags: ['exterior_plot:10_marla'],
          displayTags: ['Architecture'],
          description: 'B',
          category: 'Architecture',
          categoryId: 'architecture',
          subCategory: '10 Marla',
          subCategoryId: '10_marla',
          imageUrl: 'https://example.com/ten.jpg',
        ),
      ];

      final result = useCase(
        items: items,
        availableFilters: const ['All'],
        filters: const InspirationGalleryFilters(
          categoryId: 'architecture',
          subCategoryId: '5_marla',
        ),
        routeContext: const InspirationGalleryRouteContext(
          flowKind: 'exteriorPlotAll',
        ),
      );

      expect(
        result.visibleItems.map((item) => item.id),
        equals(['five-marla']),
      );
    });
  });

  group('BuildInspirationProductDetailsRouteArgsUseCase', () {
    test('carries aluminum-panel route payload from the gallery entry', () {
      const useCase = BuildInspirationProductDetailsRouteArgsUseCase();
      const item = InspirationGalleryItem(
        id: 'panel-1',
        title: 'Panel One',
        tag: 'Aluminum',
        allTags: ['Aluminum'],
        displayTags: ['Aluminum'],
        description: 'Panel details',
        category: 'Wardrobe & Panels',
        categoryId: 'wardrobe_panels',
        subCategory: 'Aluminum Panel',
        subCategoryId: 'aluminum_panel',
        imageUrl: 'https://example.com/panel.jpg',
      );

      final result = useCase(
        item: item,
        routePayload: const InspirationGalleryRoutePayload(
          flowKind: 'aluminumPanel',
          flowLabel: 'Panels',
          panelCount: 3,
          selectedPanelIndex: 1,
          panelDrafts: [
            {'length': '8'},
          ],
          length: '10',
          height: '7',
        ),
        routeContext: const InspirationGalleryRouteContext(
          flowKind: 'aluminumPanel',
          wardrobeSubCategoryId: 'aluminum_panel',
        ),
      );

      expect(result.flowKind, 'aluminumPanel');
      expect(result.hideProductActions, isFalse);
      expect(result.panelCount, 3);
      expect(result.selectedPanelIndex, 1);
      expect(result.length, '10');
      expect(result.height, '7');
    });
  });

  group('BuildInspirationProductSelectionActionUseCase', () {
    test('routes safety-grills selections to the dimensions flow', () {
      const useCase = BuildInspirationProductSelectionActionUseCase();
      const details = InspirationProductDetails(
        designId: 'design-1',
        title: 'Grill Design',
        previewImageUrl: 'https://example.com/grill.jpg',
        isSafetyGrillsFlow: true,
        flowLabel: 'Safety',
      );

      final result = useCase(details);

      expect(result.routeName, AppRouter.fabricatorSafetyGrillsDimensions);
      expect(result.arguments['flowKind'], 'safetyGrills');
      expect(result.arguments['title'], 'Grill Design');
    });
  });
}

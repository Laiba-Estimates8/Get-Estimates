import 'package:app/shared/config/fabricator_category_map.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FabricatorCategoryMap work categories', () {
    test('resolves labels from stable work category codes', () {
      expect(
        FabricatorCategoryMap.labelForWorkCategoryCode('FWC-1'),
        'Aluminum, uPVC & Glass',
      );
      expect(
        FabricatorCategoryMap.labelForWorkCategoryCode('FWC-2'),
        'Steel & Iron',
      );
      expect(FabricatorCategoryMap.labelForWorkCategoryCode('FWC-3'), 'Wood');
      expect(
        FabricatorCategoryMap.labelForWorkCategoryCode('FWC-4'),
        'Ceilings',
      );
    });

    test(
      'maps homeowner estimate families into the expected fabricator code',
      () {
        expect(
          FabricatorCategoryMap.workCategoryCodeForEstimateContext(
            scope: 'windows',
          ),
          'FWC-1',
        );
        expect(
          FabricatorCategoryMap.workCategoryCodeForEstimateContext(
            scope: 'wardrobe_panels_aluminum',
          ),
          'FWC-1',
        );
        expect(
          FabricatorCategoryMap.workCategoryCodeForEstimateContext(
            scope: 'railings_grills',
          ),
          'FWC-2',
        );
        expect(
          FabricatorCategoryMap.workCategoryCodeForEstimateContext(
            scope: 'main_gate',
          ),
          'FWC-2',
        );
        expect(
          FabricatorCategoryMap.workCategoryCodeForEstimateContext(
            scope: 'main_gate',
            flowLabel: 'Entrance Door',
          ),
          'FWC-3',
        );
        expect(
          FabricatorCategoryMap.workCategoryCodeForEstimateContext(
            scope: 'main_gate',
            flowLabel: 'Room Door',
          ),
          'FWC-3',
        );
        expect(
          FabricatorCategoryMap.workCategoryCodeForEstimateContext(
            scope: 'ceilings',
          ),
          'FWC-4',
        );
      },
    );
  });
}

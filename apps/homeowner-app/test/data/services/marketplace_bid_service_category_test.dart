import 'package:app/features/bid_projects/data/services/marketplace_bid_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MarketplaceFabricatorWorkCategoryResolver', () {
    test('maps window and aluminum panel bids to Aluminum, uPVC & Glass', () {
      expect(
        MarketplaceFabricatorWorkCategoryResolver.resolve(
          scope: 'windows',
          estimatePayload: const <String, dynamic>{},
        ).code,
        'FWC-1',
      );
      expect(
        MarketplaceFabricatorWorkCategoryResolver.resolve(
          scope: 'wardrobe_panels_aluminum',
          estimatePayload: const <String, dynamic>{
            'flowLabel': 'Aluminum Panel',
          },
        ).code,
        'FWC-1',
      );
    });

    test('maps steel-and-iron estimate families to FWC-2', () {
      expect(
        MarketplaceFabricatorWorkCategoryResolver.resolve(
          scope: 'railings_grills',
          estimatePayload: const <String, dynamic>{
            'flowLabel': 'Railings & Grills',
          },
        ).code,
        'FWC-2',
      );
      expect(
        MarketplaceFabricatorWorkCategoryResolver.resolve(
          scope: 'main_gate',
          estimatePayload: const <String, dynamic>{'flowLabel': 'Main Gate'},
        ).code,
        'FWC-2',
      );
    });

    test('maps door and ceiling estimate families to wood and ceilings', () {
      expect(
        MarketplaceFabricatorWorkCategoryResolver.resolve(
          scope: 'main_gate',
          estimatePayload: const <String, dynamic>{
            'flowLabel': 'Entrance Door',
          },
        ).code,
        'FWC-3',
      );
      expect(
        MarketplaceFabricatorWorkCategoryResolver.resolve(
          scope: 'main_gate',
          estimatePayload: const <String, dynamic>{'flowLabel': 'Room Door'},
        ).code,
        'FWC-3',
      );
      expect(
        MarketplaceFabricatorWorkCategoryResolver.resolve(
          scope: 'ceilings',
          estimatePayload: const <String, dynamic>{'flowLabel': 'Ceilings'},
        ).code,
        'FWC-4',
      );
    });
  });
}

import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/features/estimates/shared/data/services/window_estimate_material_pricing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Window V2 active-row contract', () {
    final estimate = <String, dynamic>{
      'width': '4 ft',
      'height': '5 ft',
      'window_type_id': 'sliding_window',
      'glazing_index': 0,
      'gauge': '0.9mm',
      'frame_color_index': 0,
      'glass_type': 'Non Tampered',
      'glass_thickness': '6mm',
      'glass_color_index': 0,
    };

    test('ignores inactive Aluminum section rows', () {
      final pricing = MaterialPricingDoc(
        pricingStructureVersion: 2,
        baseInstallationFeePkr: 0,
        linesById: const {},
        aluminumPanelHandleProfiles: const {},
        glassPricing: const {},
        aluminumSectionPricesV2: const [
          {
            'brandId': 'chawla',
            'glazing': 'Single Glaze',
            'gauge': '0.9mm',
            'operation': 'Sliding',
            'formulaType': 'PERIMETER',
            'pricePerRft': 100,
            'active': false,
          },
        ],
      );

      expect(
        WindowEstimateMaterialPricing.aluminumSectionTotalV2(
          pricing,
          estimate,
          'chawla',
        ),
        0,
      );
    });

    test('ignores inactive Aluminum color add-on rows', () {
      final pricing = MaterialPricingDoc(
        pricingStructureVersion: 2,
        baseInstallationFeePkr: 0,
        linesById: const {},
        aluminumPanelHandleProfiles: const {},
        glassPricing: const {},
        aluminumColorAddonRowsV2: const [
          {
            'brandId': 'chawla',
            'frameColorAddOn': 'White',
            'priceType': 'PER_SFT',
            'priceValue': 100,
            'active': false,
          },
        ],
      );

      expect(
        WindowEstimateMaterialPricing.aluminumAddonTotalV2(
          pricing,
          estimate,
          'chawla',
          20,
        ),
        0,
      );
    });

    test('ignores inactive glass rows', () {
      final pricing = MaterialPricingDoc(
        pricingStructureVersion: 2,
        baseInstallationFeePkr: 0,
        linesById: const {},
        aluminumPanelHandleProfiles: const {},
        glassPricing: const {},
        glassRateRowsV2: const [
          {
            'glazing': 'Single Glaze',
            'temperedStatus': 'Non-Tempered',
            'gauge': '6mm',
            'glassColor': 'Clear',
            'pricePerSft': 100,
            'active': false,
          },
        ],
      );

      expect(
        WindowEstimateMaterialPricing.glassTotalV2(
          pricing,
          estimate,
          20,
          'Aluminum',
        ),
        0,
      );
    });
  });

  group('Georgian bar V2 pricing', () {
    final pricing = MaterialPricingDoc(
      pricingStructureVersion: 2,
      baseInstallationFeePkr: 0,
      linesById: const {},
      aluminumPanelHandleProfiles: const {},
      glassPricing: const {},
      georgianBarRateRowsV2: const [
        {
          'brandId': 'chawla',
          'designId': 'grid_2x2',
          'formulaType': 'HEIGHT_1_WIDTH_1',
          'pricePerRft': 100,
          'active': true,
        },
        {
          'brandId': 'chawla',
          'designId': 'grid_3x3',
          'formulaType': 'HEIGHT_2_WIDTH_2',
          'pricePerRft': 100,
          'active': true,
        },
      ],
    );

    test('prices each pattern from its vertical and horizontal bar length', () {
      final twoByTwo = <String, dynamic>{
        'width': '4 ft',
        'height': '5 ft',
        'glazing_index': 1,
        'is_georgian_bar_enabled': true,
        'georgian_bar_design_index': 0,
      };
      final threeByThree = <String, dynamic>{
        ...twoByTwo,
        'georgian_bar_design_index': 1,
      };

      expect(
        WindowEstimateMaterialPricing.georgianBarTotalV2(
          pricing,
          twoByTwo,
          'chawla',
        ),
        900,
      );
      expect(
        WindowEstimateMaterialPricing.georgianBarTotalV2(
          pricing,
          threeByThree,
          'chawla',
        ),
        1800,
      );
    });

    test('does not charge when Georgian bars are disabled', () {
      expect(
        WindowEstimateMaterialPricing.georgianBarTotalV2(pricing, const {
          'width': '4 ft',
          'height': '5 ft',
          'glazing_index': 1,
          'is_georgian_bar_enabled': false,
          'georgian_bar_design_index': 0,
        }, 'chawla'),
        0,
      );
    });
  });

  group('Window-type mesh pricing', () {
    final pricing = MaterialPricingDoc(
      pricingStructureVersion: 2,
      baseInstallationFeePkr: 0,
      linesById: const {},
      aluminumPanelHandleProfiles: const {},
      glassPricing: const {},
      meshSlidingPkrSqft: 400,
      meshZigzagHingedPkrSqft: 700,
    );

    test('uses standard Mesh pricing for Sliding windows', () {
      final estimate = <String, dynamic>{
        'window_type_id': 'sliding_window',
        'has_mesh': true,
      };

      expect(WindowEstimateMaterialPricing.meshLabel(estimate), 'Mesh');
      expect(
        WindowEstimateMaterialPricing.meshRatePkrSqft(pricing, estimate),
        400,
      );
      expect(WindowEstimateMaterialPricing.hasMesh(estimate), isTrue);
    });

    test('uses Zigzag Fly Mesh pricing for Open Hinged windows', () {
      final estimate = <String, dynamic>{
        'window_type_id': 'open_hinged_window',
        'has_mesh': true,
      };

      expect(
        WindowEstimateMaterialPricing.meshLabel(estimate),
        'Zigzag Fly Mesh',
      );
      expect(
        WindowEstimateMaterialPricing.meshRatePkrSqft(pricing, estimate),
        700,
      );
      expect(WindowEstimateMaterialPricing.hasMesh(estimate), isTrue);
    });

    test('never enables or prices mesh for Fixed windows', () {
      final estimate = <String, dynamic>{
        'window_type_id': 'fixed_window',
        'has_mesh': true,
      };

      expect(WindowEstimateMaterialPricing.meshLabel(estimate), isNull);
      expect(
        WindowEstimateMaterialPricing.meshRatePkrSqft(pricing, estimate),
        0,
      );
      expect(WindowEstimateMaterialPricing.hasMesh(estimate), isFalse);
    });

    test('uses the hinged rate as a legacy Sliding fallback', () {
      final legacyPricing = MaterialPricingDoc.fromFirestore(const {
        'meshZigzagHingedPkrSqft': 650,
      });

      expect(legacyPricing.meshSlidingPkrSqft, 650);
      expect(legacyPricing.meshZigzagHingedPkrSqft, 650);
    });
  });
}

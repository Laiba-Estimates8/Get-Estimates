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

    test('prices active Aluminum section rows per square foot', () {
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
            'pricePerSqft': 100,
            'active': true,
          },
        ],
      );

      expect(
        WindowEstimateMaterialPricing.aluminumSectionTotalV2(
          pricing,
          estimate,
          'chawla',
        ),
        2000,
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
      georgianBarPkrSqft: 100,
    );

    test('prices Georgian Bar from the window area', () {
      final twoByTwo = <String, dynamic>{
        'width': '4 ft',
        'height': '5 ft',
        'glazing_index': 1,
        'is_georgian_bar_enabled': true,
      };

      expect(
        WindowEstimateMaterialPricing.georgianBarTotalV2(pricing, twoByTwo),
        2000,
      );
    });

    test('does not charge when Georgian bars are disabled', () {
      expect(
        WindowEstimateMaterialPricing.georgianBarTotalV2(pricing, const {
          'width': '4 ft',
          'height': '5 ft',
          'glazing_index': 1,
          'is_georgian_bar_enabled': false,
        }),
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

    test('does not add a separate mesh rate for Sliding windows', () {
      final estimate = <String, dynamic>{
        'window_type_id': 'sliding_window',
        'has_mesh': true,
      };

      expect(WindowEstimateMaterialPricing.meshLabel(estimate), 'Mesh');
      expect(
        WindowEstimateMaterialPricing.meshRatePkrSqft(pricing, estimate),
        0,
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

    test('keeps the hinged rate as the only mesh pricing contract', () {
      final legacyPricing = MaterialPricingDoc.fromFirestore(const {
        'meshZigzagHingedPkrSqft': 650,
      });

      expect(legacyPricing.meshSlidingPkrSqft, 650);
      expect(legacyPricing.meshZigzagHingedPkrSqft, 650);
    });
  });
}

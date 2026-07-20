import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/features/estimates/shared/data/services/material_estimate_pricing_subscription.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MaterialPricingDoc category contracts', () {
    test('maps Automatic Gate to the product automatic pricing row', () {
      expect(materialPricePillarFirestoreKey('Automatic'), 'automatic');
    });

    test('bundled defaults cover every implemented non-window estimate', () {
      final doc = MaterialPricingDoc.defaults();

      expect(doc.baseInstallationFeePkr, 0);
      expect(doc.rateFor(MaterialPricingDoc.lineMainGates), greaterThan(0));
      expect(doc.rateFor(MaterialPricingDoc.lineRailings), greaterThan(0));
      expect(doc.rateFor(MaterialPricingDoc.lineSafetyGrills), greaterThan(0));
      expect(doc.rateFor(MaterialPricingDoc.lineCeilings), greaterThan(0));
      expect(
        doc.rateFor(MaterialPricingDoc.lineWardrobePanelsAluminum),
        greaterThan(0),
      );
    });

    test('legacy railings price migrates to promoted category lines', () {
      final doc = MaterialPricingDoc.fromFirestore({
        'lines': [
          {
            'id': MaterialPricingDoc.lineRailingsGrills,
            'label': 'Legacy Railings & Grills',
            'pricePerSqft': 3456,
          },
        ],
      });

      expect(doc.rateFor(MaterialPricingDoc.lineRailings), 3456);
      expect(doc.rateFor(MaterialPricingDoc.lineSafetyGrills), 3456);
    });

    test('wardrobe total prices each panel from its own selections', () {
      final doc = MaterialPricingDoc.defaults();
      final drafts = <Map<String, dynamic>>[
        {
          'handleProfileIndex': 0,
          'glassType': 'Non Tempered',
          'glassColor': 'Clear',
          'panelColor': 'Brown',
        },
        {
          'handleProfileIndex': 3,
          'glassType': 'Tempered',
          'glassColor': 'Brown',
          'panelColor': 'Golden Anodize',
        },
      ];

      final expected = drafts.fold<double>(
        0,
        (sum, draft) => sum + 10 * doc.aluminumWardrobePanelRatePkrSqft(draft),
      );
      final total = doc.aluminumWardrobePanelsTotalPkr(
        perPanelAreaSqFt: 10,
        panelCount: 2,
        panelDrafts: drafts,
      );

      expect(total, expected);
      expect(
        doc.aluminumWardrobePanelRatePkrSqft(drafts[0]),
        isNot(doc.aluminumWardrobePanelRatePkrSqft(drafts[1])),
      );
    });
  });
}

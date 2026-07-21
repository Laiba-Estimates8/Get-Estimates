import 'package:app/features/estimates/aluminum_panels/domain/wardrobe_panel_product_estimate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WardrobePanelProductEstimate', () {
    test(
      'uses total wardrobe area and the selected product square-foot rate',
      () {
        expect(
          WardrobePanelProductEstimate.totalPkr(
            widthFt: 10,
            heightFt: 7,
            pricePerSqft: 2160,
          ),
          151200,
        );
      },
    );

    test('does not multiply area by opening-panel count', () {
      expect(
        WardrobePanelProductEstimate.areaSqFt(widthFt: 12, heightFt: 8),
        96,
      );
    });

    test('rejects missing, negative, and non-finite pricing inputs', () {
      expect(
        WardrobePanelProductEstimate.totalPkr(
          widthFt: 10,
          heightFt: 7,
          pricePerSqft: 0,
        ),
        0,
      );
      expect(
        WardrobePanelProductEstimate.totalPkr(
          widthFt: double.infinity,
          heightFt: 7,
          pricePerSqft: 100,
        ),
        0,
      );
    });
  });
}

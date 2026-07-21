import 'package:app/app/router/app_router.dart';
import 'package:app/features/estimates/shared/presentation/support/saved_estimate_navigation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('wardrobe panel saved estimates retain product pricing on reopen', () {
    final document = <String, dynamic>{
      'type': 'Wardrobe Panels',
      'designId': 'wardrobe-panel-1',
      'title': 'Fluted Walnut Panel',
      'lengthText': '10ft',
      'heightText': '7ft',
      'productId': 'product-123',
      'materialPricePerSqft': 2160,
    };

    expect(
      savedEstimateDetailRoute(document),
      AppRouter.homeOwnerAluminumPanelsSummary,
    );
    expect(
      savedEstimateDetailArguments(document),
      containsPair('productId', 'product-123'),
    );
    expect(
      savedEstimateDetailArguments(document),
      containsPair('materialPricePerSqft', 2160),
    );
  });
}

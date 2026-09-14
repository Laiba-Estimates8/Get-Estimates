import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_catalog/src/gallery_route_visibility.dart';

void main() {
  test('general and estimate galleries exclude architecture metadata', () {
    for (final flow in ['', 'windowEstimate', 'mainGate']) {
      for (final record in [
        (' Architecture ', <String>[]),
        ('', ['exterior_plot:5_marla']),
        ('', ['home_category:architecture']),
      ]) {
        expect(
          isProductVisibleInGalleryRoute(
            flowKind: flow,
            categoryId: record.$1,
            tags: record.$2,
          ),
          isFalse,
        );
      }
      expect(
        isProductVisibleInGalleryRoute(
          flowKind: flow,
          categoryId: 'windows',
          tags: const [],
        ),
        isTrue,
      );
    }
  });

  test('home architecture routes retain architecture products', () {
    for (final flow in ['exteriorPlot', 'exteriorPlotAll']) {
      expect(
        isProductVisibleInGalleryRoute(
          flowKind: flow,
          categoryId: 'architecture',
          tags: const ['exterior_plot:5_marla'],
        ),
        isTrue,
      );
    }
  });
}

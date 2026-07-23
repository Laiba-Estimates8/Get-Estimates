import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/estimates/windows/domain/support/window_product_tag_defaults.dart';

void main() {
  group('WindowProductTagDefaults', () {
    test('reads the window type from the technical product tag', () {
      final type = WindowProductTagDefaults.windowTypeId(
        technicalTags: const ['window_type:sliding_window'],
        displayTags: const ['Windows'],
      );

      expect(type, 'sliding_window');
    });

    test('falls back to product copy for hinged and fixed windows', () {
      expect(
        WindowProductTagDefaults.windowTypeId(
          technicalTags: const [],
          displayTags: const ['Casement Window'],
        ),
        'open_hinged_window',
      );
      expect(
        WindowProductTagDefaults.windowTypeId(
          technicalTags: const [],
          displayTags: const [],
          title: 'Fixed picture window',
        ),
        'fixed_window',
      );
    });

    test('defaults products without glazing tags to single glaze', () {
      expect(
        WindowProductTagDefaults.glazingIndex(
          technicalTags: const ['window_type:sliding_window'],
          displayTags: const ['Aluminum'],
        ),
        0,
      );
    });

    test('defaults products supporting both glazing types to single glaze', () {
      expect(
        WindowProductTagDefaults.glazingIndex(
          technicalTags: const [
            'window_glazing:both',
            'glazing:single',
            'glazing:double',
          ],
          displayTags: const ['Single Glaze', 'Double Glaze'],
        ),
        0,
      );
    });

    test('Georgian bar selects double glaze and enables the bar', () {
      const technicalTags = ['georgian_bar:yes'];

      expect(
        WindowProductTagDefaults.hasGeorgianBar(
          technicalTags: technicalTags,
          displayTags: const [],
        ),
        isTrue,
      );
      expect(
        WindowProductTagDefaults.glazingIndex(
          technicalTags: technicalTags,
          displayTags: const [],
        ),
        1,
      );
    });

    test('an explicit no does not enable the Georgian bar', () {
      expect(
        WindowProductTagDefaults.hasGeorgianBar(
          technicalTags: const ['georgian_bar:no'],
          displayTags: const ['Georgian Bar: No'],
        ),
        isFalse,
      );
    });

    test('reads the Georgian design subtag and mesh tag', () {
      expect(
        WindowProductTagDefaults.georgianBarDesignIndex(const [
          'georgian_bar_design:grid_2x3',
        ]),
        2,
      );
      expect(
        WindowProductTagDefaults.hasMesh(
          technicalTags: const ['window_mesh:yes'],
          displayTags: const [],
        ),
        isTrue,
      );
    });

    test('reads the hinged-window fly mesh tag', () {
      expect(
        WindowProductTagDefaults.hasMesh(
          technicalTags: const ['window_fly_mesh:yes'],
          displayTags: const ['Zigzag Fly Mesh: Yes'],
        ),
        isTrue,
      );
      expect(
        WindowProductTagDefaults.hasMesh(
          technicalTags: const ['window_fly_mesh:no'],
          displayTags: const [],
        ),
        isFalse,
      );
    });

    test('reads panel count and defaults fixed windows to one panel', () {
      expect(
        WindowProductTagDefaults.panelCount(const [
          'window_panels:3',
        ], 'sliding_window'),
        3,
      );
      expect(WindowProductTagDefaults.panelCount(const [], 'fixed_window'), 1);
      expect(
        WindowProductTagDefaults.panelCount(const [], 'sliding_window'),
        2,
      );
    });
  });
}

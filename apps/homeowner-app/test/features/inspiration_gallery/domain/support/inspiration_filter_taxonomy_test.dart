import 'package:app/features/inspiration_gallery/domain/support/inspiration_filter_taxonomy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'uses the document hierarchy for main category, subcategory, and tags',
    () {
      expect(
        InspirationFilterTaxonomy.subcategoriesFor('main_gate'),
        containsAll(<String>['Modern Gate', 'Classic Gate']),
      );
      expect(
        InspirationFilterTaxonomy.tagsFor('main_gate', 'Modern Gate'),
        containsAll(<String>['Ultra-Modern', 'CNC Design', 'Fluted Glass']),
      );
    },
  );

  test('returns the combined tag list until a subcategory is selected', () {
    final tags = InspirationFilterTaxonomy.tagsFor('architecture', '');
    expect(tags, containsAll(<String>['Modern', 'Classic', 'Neo-Classic']));
    expect(tags.toSet().length, tags.length);
  });
}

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

  test('includes style group names in a category-wide tag list', () {
    final tags = InspirationFilterTaxonomy.tagsFor('main_gate', '');
    expect(tags, containsAll(<String>['Modern Gate', 'Classic Gate']));
  });

  test('ceilings keeps its tags when a room subcategory is selected', () {
    final tags = InspirationFilterTaxonomy.tagsFor('ceilings', 'bedroom');
    expect(tags, containsAll(<String>['Cove', 'Layered', 'Curvilinear']));
  });

  test('railings and grills use their synchronized category lists', () {
    expect(
      InspirationFilterTaxonomy.tagsFor('railings', ''),
      containsAll(<String>['MS Railing', 'Glass Terrace Railing', 'CNC']),
    );
    expect(
      InspirationFilterTaxonomy.tagsFor('grills', ''),
      containsAll(<String>['Safety Grill', 'CNC Safety Grill']),
    );
    expect(
      InspirationFilterTaxonomy.tagsFor('grills', ''),
      isNot(contains('Glass Railing')),
    );
  });
}

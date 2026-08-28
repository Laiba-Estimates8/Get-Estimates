import 'package:app/features/architect_workspace/domain/architect_design_taxonomy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exposes the seven canonical Architect upload categories', () {
    expect(
      ArchitectDesignTaxonomy.categories.map((category) => category.id),
      <String>[
        'doors_gate',
        'windows',
        'railings_and_grills',
        'wardrobe_panels',
        'space_designer',
        'ceilings',
        'architecture',
      ],
    );
  });

  test('only categories with taxonomy children expose subcategories', () {
    expect(
      ArchitectDesignTaxonomy.categories
          .where((category) => category.hasSubcategories)
          .map((category) => category.id),
      containsAll(<String>[
        'doors_gate',
        'railings_and_grills',
        'wardrobe_panels',
        'space_designer',
        'ceilings',
        'windows',
        'architecture',
      ]),
    );
    expect(
      ArchitectDesignTaxonomy.categories.where(
        (category) => !category.hasSubcategories,
      ),
      isEmpty,
    );
  });

  test('matches the supplied subcategory labels', () {
    expect(
      ArchitectDesignTaxonomy.categoryById(
        'windows',
      )!.subcategories.map((item) => item.label),
      <String>['Sliding', 'Open Hinged', 'Fixed'],
    );
    expect(
      ArchitectDesignTaxonomy.categoryById(
        'architecture',
      )!.subcategories.map((item) => item.label),
      <String>['5 Marla', '8 Marla', '10 Marla', '1 Kanal', '2 Kanal'],
    );
  });
}

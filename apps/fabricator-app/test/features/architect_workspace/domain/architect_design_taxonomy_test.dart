import 'package:app/features/architect_workspace/domain/architect_design_taxonomy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('matches the twelve admin categories and canonical storage IDs', () {
    expect(ArchitectDesignTaxonomy.categories.map((c) => c.id), [
      'main_gate', 'entrance_door', 'room_door', 'windows', 'railings', 'safety_grills',
      'kitchen_cabinets', 'clothing_wardrobe', 'wardrobe_panels', 'space_designer', 'ceilings', 'architecture',
    ]);
    expect(ArchitectDesignTaxonomy.categories.where((c) => c.requiredSubcategory).map((c) => c.id), ['space_designer', 'ceilings']);
    expect(ArchitectDesignTaxonomy.categoryById('space_designer')!.subcategories.length, 12);
    expect(ArchitectDesignTaxonomy.categoryById('ceilings')!.subcategories.length, 12);
  });
  test('room tags preserve admin distinctions and missing presets', () {
    List<String> tags(String c, [String? s]) => ArchitectDesignTaxonomy.tagGroups(c,s).expand((g) => g.options).toList();
    expect(tags('space_designer','bathroom'), containsAll(['Powder room','Cloakroom','Floating']));
    expect(tags('space_designer','toilet'), isNot(contains('Powder room')));
    expect(tags('space_designer','office'), contains('Executive'));
    expect(tags('space_designer','attic'), isEmpty);
    expect(tags('windows'), isEmpty);
    expect(tags('kitchen_cabinets'), contains('Handle less'));
    expect(tags('wardrobe_panels'), contains('Wardrobe Door'));
  });
}

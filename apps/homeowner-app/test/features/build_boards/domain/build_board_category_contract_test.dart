import 'package:app/features/build_boards/domain/build_board_category_contract.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Build from Scratch supports the approved board-only estimates', () {
    expect(
      BuildBoardCategoryContract.buildCategories,
      orderedEquals(const [
        'Architecture',
        'Main Gate',
        'Entrance Door',
        'Room Door',
        'Window',
        'Railing',
        'Safety Grills',
        'Ceilings',
        'Estimation',
      ]),
    );
    for (final category in BuildBoardCategoryContract.buildCategories) {
      expect(
        BuildBoardCategoryContract.supportsEstimateCreation(category),
        category != 'Estimation',
        reason: category,
      );
    }
  });

  test('Renovation categories save designs and never create estimates', () {
    for (final category in BuildBoardCategoryContract.renovationCategories) {
      expect(
        BuildBoardCategoryContract.supportsDesignSaving(category),
        isTrue,
        reason: category,
      );
    }
    for (final browseOnly in const [
      'Kitchen Cabinets',
      'Clothing Wardrobe',
      'Space Designer',
    ]) {
      expect(
        BuildBoardCategoryContract.supportsEstimateCreation(browseOnly),
        isFalse,
        reason: browseOnly,
      );
    }
  });
}

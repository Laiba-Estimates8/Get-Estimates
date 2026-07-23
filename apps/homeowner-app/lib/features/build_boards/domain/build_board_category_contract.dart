enum BuildBoardCategoryMode { build, renovation }

class BuildBoardCategoryContract {
  const BuildBoardCategoryContract._();

  static const buildCategories = <String>[
    'Architecture',
    'Main Gate',
    'Entrance Door',
    'Room Door',
    'Window',
    'Railing',
    'Safety Grills',
    'Ceilings',
    'Estimation',
  ];

  static const renovationCategories = <String>[
    'Architecture',
    'Main Gate',
    'Entrance Door',
    'Room Door',
    'Window',
    'Railing',
    'Safety Grills',
    'Kitchen Cabinets',
    'Clothing Wardrobe',
    'Wardrobe Panels',
    'Space Designer',
    'Ceilings',
  ];

  static bool supportsEstimateCreation(String category) =>
      buildCategories.contains(category) && category != 'Estimation';

  static bool supportsDesignSaving(String category) =>
      renovationCategories.contains(category);
}

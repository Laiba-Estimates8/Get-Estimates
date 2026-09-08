bool isHomeownerSubcategoryVisible(String categoryId, String subcategoryId) {
  final id = subcategoryId.trim().toLowerCase();
  return switch (categoryId) {
    'space_designer' => id != 'attic',
    'ceilings' => id != 'attic' && id != 'toilet',
    _ => true,
  };
}

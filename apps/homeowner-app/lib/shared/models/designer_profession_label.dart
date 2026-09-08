String designerProfessionLabel(Object? value) {
  final role = value.toString().trim().toLowerCase().replaceAll('_', ' ');
  return switch (role) {
    'architect' => 'Architect',
    'interior designer' || 'interiordesigner' => 'Interior Designer',
    _ => 'Designer',
  };
}

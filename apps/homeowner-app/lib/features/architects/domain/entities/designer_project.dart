class DesignerProject {
  const DesignerProject({
    this.id = '',
    required this.title,
    this.description = '',
    this.images = const [],
    this.location = '',
    this.date = '',
    this.price = '',
  });
  final String id;
  final String title;
  final String description;
  final List<String> images;
  final String location;
  final String date;
  final String price;

  factory DesignerProject.fromMap(Map<String, dynamic> map) {
    String first(List<String> keys, [String fallback = '']) {
      for (final key in keys) {
        final value = map[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      return fallback;
    }

    final images = <String>[];
    void add(Object? value) {
      if (value is! String ||
          value.trim().isEmpty ||
          images.contains(value.trim())) {
        return;
      }
      images.add(value.trim());
    }

    add(first(['imageUrl', 'coverImageUrl', 'image', 'assetUrl']));
    for (final key in ['assetUrls', 'imageUrls', 'galleryImageUrls']) {
      if (map[key] is List) {
        for (final value in map[key] as List) {
          add(value);
        }
      }
    }
    return DesignerProject(
      id: first(['id', 'projectId']),
      title: first(['title', 'name'], 'Architecture project'),
      description: first(['detail', 'description', 'summary']),
      images: List.unmodifiable(images),
      location: first(['location', 'locationLabel']),
      date: first(['completedOn', 'date']),
      price: first(['priceLabel', 'budget']),
    );
  }
}

class CarouselProduct {
  const CarouselProduct({
    required this.designId,
    required this.productId,
    required this.title,
    required this.images,
    required this.description,
    required this.descriptionHtml,
    required this.tags,
    required this.imageKinds,
    required this.imageLocks,
  });
  final String designId;
  final String productId;
  final String title;
  final List<String> images;
  final String description;
  final String descriptionHtml;
  final List<String> tags;
  final List<String> imageKinds;
  final List<bool> imageLocks;
}

class CarouselSource {
  const CarouselSource(this.collection, this.id);
  final String collection;
  final String id;

  // Feed IDs are namespaced source references, not new product identities.
  static CarouselSource fromFeedId(String feedId) {
    for (final entry in const {
      'gallery_': 'inspiration_gallery',
      'product_': 'products',
    }.entries) {
      if (feedId.startsWith(entry.key)) {
        final id = feedId.substring(entry.key.length);
        if (id.isNotEmpty && !id.contains('/')) {
          return CarouselSource(entry.value, id);
        }
      }
    }
    throw const FormatException('Invalid carousel source reference');
  }
}

class SharedProduct {
  const SharedProduct({
    required this.id,
    required this.designId,
    required this.title,
    required this.description,
    required this.imageUrl,
  });
  final String id;
  final String designId;
  final String title;
  final String description;
  final String imageUrl;

  Map<String, String> toMap() => {
    'id': id,
    'designId': designId,
    'title': title,
    'description': description.length > 4000
        ? description.substring(0, 4000)
        : description,
    'imageUrl': imageUrl.startsWith('https://') ? imageUrl : '',
  };
  String get text => 'Shared product: $title';
}

class ProductShareChat {
  const ProductShareChat({
    required this.id,
    required this.name,
    required this.designer,
    this.subtitle = '',
    this.avatarUrl = '',
  });
  final String id;
  final String name;
  final bool designer;
  final String subtitle;
  final String avatarUrl;
}

abstract class ProductShareRepository {
  Future<List<ProductShareChat>> loadChats();
  Future<void> send(ProductShareChat chat, SharedProduct product);
}

class CartItem {
  const CartItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.unitPricePkr,
    required this.quantity,
    this.imageAsset,
    this.previewImageUrl,
    this.categoryId,
  });

  final String id;
  final String title;
  final String subtitle;
  final int unitPricePkr;
  final int quantity;
  final String? imageAsset;
  final String? previewImageUrl;
  final String? categoryId;

  bool get isArchitecture => categoryId == 'architecture';

  CartItem copyWith({int? quantity}) {
    return CartItem(
      id: id,
      title: title,
      subtitle: subtitle,
      unitPricePkr: unitPricePkr,
      quantity: quantity ?? this.quantity,
      imageAsset: imageAsset,
      previewImageUrl: previewImageUrl,
      categoryId: categoryId,
    );
  }

  int get linePricePkr => unitPricePkr * quantity;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'unitPricePkr': unitPricePkr,
      'quantity': quantity,
      if (imageAsset != null && imageAsset!.trim().isNotEmpty)
        'imageAsset': imageAsset,
      if (previewImageUrl != null && previewImageUrl!.trim().isNotEmpty)
        'previewImageUrl': previewImageUrl,
      if (categoryId != null && categoryId!.trim().isNotEmpty)
        'categoryId': categoryId,
    };
  }

  static CartItem? fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    if (id.isEmpty) return null;
    final title = json['title']?.toString() ?? '';
    final subtitle = json['subtitle']?.toString() ?? '';
    final unitPricePkr = _readInt(json['unitPricePkr']);
    final quantity = _readInt(json['quantity']);
    if (unitPricePkr == null || quantity == null || quantity < 1) return null;
    final imageAsset = json['imageAsset']?.toString();
    final previewImageUrl = json['previewImageUrl']?.toString();
    final categoryId = json['categoryId']?.toString();
    return CartItem(
      id: id,
      title: title,
      subtitle: subtitle,
      unitPricePkr: unitPricePkr,
      quantity: quantity,
      imageAsset: imageAsset != null && imageAsset.trim().isNotEmpty
          ? imageAsset.trim()
          : null,
      previewImageUrl:
          previewImageUrl != null && previewImageUrl.trim().isNotEmpty
          ? previewImageUrl.trim()
          : null,
      categoryId: categoryId != null && categoryId.trim().isNotEmpty
          ? categoryId.trim()
          : null,
    );
  }

  static int? _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}

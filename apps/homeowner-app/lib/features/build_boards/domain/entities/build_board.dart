class BuildBoard {
  final String id;
  final String title;
  final String type; // 'scratch' | 'remodel'
  final DateTime createdAt;
  final String? description;
  final String? imageAsset;
  final String? category; // construction category for 'scratch' boards

  const BuildBoard({
    required this.id,
    required this.title,
    required this.type,
    required this.createdAt,
    this.description,
    this.imageAsset,
    this.category,
  });

  BuildBoard copyWith({
    String? id,
    String? title,
    String? type,
    DateTime? createdAt,
    String? description,
    String? imageAsset,
    String? category,
  }) {
    return BuildBoard(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      description: description ?? this.description,
      imageAsset: imageAsset ?? this.imageAsset,
      category: category ?? this.category,
    );
  }
}

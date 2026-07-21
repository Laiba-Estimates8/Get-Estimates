class BuildBoardSavedDesign {
  const BuildBoardSavedDesign({
    required this.designId,
    required this.title,
    this.previewImageUrl = '',
    this.productId,
    this.routeArguments = const <String, dynamic>{},
  });

  final String designId;
  final String title;
  final String previewImageUrl;
  final String? productId;
  final Map<String, dynamic> routeArguments;

  factory BuildBoardSavedDesign.fromJson(Map<String, dynamic> json) {
    final rawArguments = json['routeArguments'];
    return BuildBoardSavedDesign(
      designId: json['designId']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Saved design',
      previewImageUrl: json['previewImageUrl']?.toString() ?? '',
      productId: json['productId']?.toString(),
      routeArguments: rawArguments is Map
          ? Map<String, dynamic>.from(rawArguments)
          : const <String, dynamic>{},
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'designId': designId,
    'title': title,
    'previewImageUrl': previewImageUrl,
    if (productId != null) 'productId': productId,
    'routeArguments': routeArguments,
  };
}

class BuildBoardFolder {
  const BuildBoardFolder({
    required this.id,
    required this.title,
    required this.categoryKey,
    this.savedEstimateDesignIds = const [],
    this.savedDesigns = const [],
  });

  final String id;
  final String title;
  final String categoryKey;
  final List<String> savedEstimateDesignIds;
  final List<BuildBoardSavedDesign> savedDesigns;

  factory BuildBoardFolder.fromJson(Map<String, dynamic> json) {
    return BuildBoardFolder(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled folder',
      categoryKey: json['categoryKey']?.toString() ?? '',
      savedEstimateDesignIds:
          (json['savedEstimateDesignIds'] as List<dynamic>? ?? const [])
              .map((id) => id.toString())
              .where((id) => id.isNotEmpty)
              .toList(growable: false),
      savedDesigns: (json['savedDesigns'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (design) => BuildBoardSavedDesign.fromJson(
              Map<String, dynamic>.from(design),
            ),
          )
          .where((design) => design.designId.isNotEmpty)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'categoryKey': categoryKey,
    'savedEstimateDesignIds': savedEstimateDesignIds,
    'savedDesigns': savedDesigns
        .map((design) => design.toJson())
        .toList(growable: false),
  };

  BuildBoardFolder copyWith({
    String? id,
    String? title,
    String? categoryKey,
    List<String>? savedEstimateDesignIds,
    List<BuildBoardSavedDesign>? savedDesigns,
  }) {
    return BuildBoardFolder(
      id: id ?? this.id,
      title: title ?? this.title,
      categoryKey: categoryKey ?? this.categoryKey,
      savedEstimateDesignIds:
          savedEstimateDesignIds ?? this.savedEstimateDesignIds,
      savedDesigns: savedDesigns ?? this.savedDesigns,
    );
  }
}

class BuildBoard {
  final String id;
  final String title;
  final String type; // 'scratch' | 'remodel'
  final DateTime createdAt;
  final String? description;
  final String? imageAsset;
  final String? category; // construction category for 'scratch' boards
  final List<BuildBoardFolder> folders;

  const BuildBoard({
    required this.id,
    required this.title,
    required this.type,
    required this.createdAt,
    this.description,
    this.imageAsset,
    this.category,
    this.folders = const [],
  });

  factory BuildBoard.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.tryParse(json['createdAt']?.toString() ?? '');
    return BuildBoard(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled board',
      type: json['type'] == 'remodel' ? 'remodel' : 'scratch',
      createdAt: createdAt ?? DateTime.now(),
      description: json['description']?.toString(),
      imageAsset: json['imageAsset']?.toString(),
      category: json['category']?.toString(),
      folders: (json['folders'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (folder) =>
                BuildBoardFolder.fromJson(Map<String, dynamic>.from(folder)),
          )
          .where(
            (folder) => folder.id.isNotEmpty && folder.categoryKey.isNotEmpty,
          )
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'type': type,
    'createdAt': createdAt.toIso8601String(),
    'description': description,
    'imageAsset': imageAsset,
    'category': category,
    'folders': folders.map((folder) => folder.toJson()).toList(growable: false),
  };

  BuildBoard copyWith({
    String? id,
    String? title,
    String? type,
    DateTime? createdAt,
    String? description,
    String? imageAsset,
    String? category,
    List<BuildBoardFolder>? folders,
  }) {
    return BuildBoard(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      description: description ?? this.description,
      imageAsset: imageAsset ?? this.imageAsset,
      category: category ?? this.category,
      folders: folders ?? this.folders,
    );
  }
}

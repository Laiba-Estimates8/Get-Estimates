class FabricatorPastProject {
  const FabricatorPastProject({
    required this.id,
    required this.title,
    required this.summary,
    required this.description,
    required this.locationLabel,
    required this.startedOn,
    required this.completedOn,
    required this.priceLabel,
    required this.displayOrder,
    required this.tags,
    required this.imageUris,
    this.isPublishedOnProfile = true,
  });

  final String id;
  final String title;
  final String summary;
  final String description;
  final String locationLabel;
  final String startedOn;
  final String completedOn;
  final String priceLabel;
  final int displayOrder;
  final List<String> tags;
  final List<String> imageUris;
  final bool isPublishedOnProfile;

  String get coverImageUri => imageUris.isEmpty ? '' : imageUris.first;

  int get imageCount => imageUris.length;

  FabricatorPastProject copyWith({
    String? id,
    String? title,
    String? summary,
    String? description,
    String? locationLabel,
    String? startedOn,
    String? completedOn,
    String? priceLabel,
    int? displayOrder,
    List<String>? tags,
    List<String>? imageUris,
    bool? isPublishedOnProfile,
  }) {
    return FabricatorPastProject(
      id: id ?? this.id,
      title: title ?? this.title,
      summary: summary ?? this.summary,
      description: description ?? this.description,
      locationLabel: locationLabel ?? this.locationLabel,
      startedOn: startedOn ?? this.startedOn,
      completedOn: completedOn ?? this.completedOn,
      priceLabel: priceLabel ?? this.priceLabel,
      displayOrder: displayOrder ?? this.displayOrder,
      tags: tags ?? this.tags,
      imageUris: imageUris ?? this.imageUris,
      isPublishedOnProfile: isPublishedOnProfile ?? this.isPublishedOnProfile,
    );
  }
}

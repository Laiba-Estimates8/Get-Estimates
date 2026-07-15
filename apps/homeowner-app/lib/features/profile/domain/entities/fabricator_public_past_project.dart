class FabricatorPublicPastProject {
  const FabricatorPublicPastProject({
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

  String get coverImageUri => imageUris.isEmpty ? '' : imageUris.first;
}

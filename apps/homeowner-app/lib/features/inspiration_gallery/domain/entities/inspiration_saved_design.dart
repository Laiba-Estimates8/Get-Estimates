class InspirationSavedDesign {
  const InspirationSavedDesign({
    required this.designId,
    required this.title,
    required this.previewImageUrl,
    this.productId,
  });

  final String designId;
  final String title;
  final String previewImageUrl;
  final String? productId;
}

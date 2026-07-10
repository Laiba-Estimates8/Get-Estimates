class SavedEstimate {
  const SavedEstimate({
    required this.designId,
    required this.title,
    required this.dateText,
    this.folderIconId,
    this.flowLabel,
    this.lengthText,
    this.heightText,
    this.pillarOption,
    this.previewImageAsset,
    this.productId,
    this.inspirationDesignId,
    this.productDescription,
    this.materialPricePerSqft,
  });

  final String designId;
  final String title;
  final String dateText;
  final String? folderIconId;
  final String? flowLabel;
  final String? lengthText;
  final String? heightText;
  final String? pillarOption;
  final String? previewImageAsset;
  final String? productId;
  final String? inspirationDesignId;
  final String? productDescription;
  final double? materialPricePerSqft;
}

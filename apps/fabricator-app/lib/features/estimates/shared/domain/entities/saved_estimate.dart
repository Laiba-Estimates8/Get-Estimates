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
    this.materialPricePerSqft,
    this.totalPkr,
    this.quantity = 1,
    this.windowEstimates = const <Map<String, dynamic>>[],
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
  final double? materialPricePerSqft;
  final double? totalPkr;
  final int quantity;
  final List<Map<String, dynamic>> windowEstimates;
}

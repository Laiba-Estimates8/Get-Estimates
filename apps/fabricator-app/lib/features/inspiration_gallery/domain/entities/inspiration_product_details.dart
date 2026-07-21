class InspirationProductDetails {
  const InspirationProductDetails({
    required this.designId,
    required this.title,
    this.productId,
    this.windowEstimates,
    this.previewImageAsset,
    this.previewImageUrl,
    this.fallbackImageUrl = '',
    this.galleryImageUrls = const <String>[],
    this.description = '',
    this.descriptionHtml = '',
    this.displayTags = const <String>[],
    this.materialType = 'UPVC',
    this.isSafetyGrillsFlow = false,
    this.isMainGateFlow = false,
    this.flowKind,
    this.flowLabel,
    this.hideActionButtons = false,
    this.selectedWindowIndexForGallery = 0,
    this.aluminumPanelCount,
    this.aluminumSelectedPanelIndex,
    this.aluminumLengthText,
    this.aluminumHeightText,
    this.aluminumPanelDrafts = const <Map<String, dynamic>>[],
  });

  final String designId;
  final String title;
  final String? productId;
  final List<dynamic>? windowEstimates;
  final String? previewImageAsset;
  final String? previewImageUrl;
  final String fallbackImageUrl;
  final List<String> galleryImageUrls;
  final String description;
  final String descriptionHtml;
  final List<String> displayTags;
  final String materialType;
  final bool isSafetyGrillsFlow;
  final bool isMainGateFlow;
  final String? flowKind;
  final String? flowLabel;
  final bool hideActionButtons;
  final int selectedWindowIndexForGallery;
  final int? aluminumPanelCount;
  final int? aluminumSelectedPanelIndex;
  final String? aluminumLengthText;
  final String? aluminumHeightText;
  final List<Map<String, dynamic>> aluminumPanelDrafts;
}

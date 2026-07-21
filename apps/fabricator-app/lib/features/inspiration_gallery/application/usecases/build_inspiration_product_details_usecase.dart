import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_product_details.dart';

class BuildInspirationProductDetailsUseCase {
  const BuildInspirationProductDetailsUseCase();

  InspirationProductDetails call(
    InspirationProductDetailsRoutePayload payload,
  ) {
    return InspirationProductDetails(
      designId: payload.designId,
      title: payload.title,
      productId: payload.productId,
      windowEstimates: payload.windowEstimates,
      previewImageAsset: payload.previewImageAsset,
      previewImageUrl: payload.previewImageUrl,
      fallbackImageUrl: payload.fallbackImageUrl,
      galleryImageUrls: payload.galleryImageUrls,
      description: payload.description,
      descriptionHtml: payload.descriptionHtml,
      displayTags: payload.displayTags,
      materialType: payload.materialType,
      isSafetyGrillsFlow: payload.isSafetyGrillsFlow,
      isMainGateFlow: payload.isMainGateFlow,
      flowKind: payload.flowKind,
      flowLabel: payload.flowLabel,
      hideActionButtons: payload.hideProductActions,
      selectedWindowIndexForGallery: payload.selectedWindowIndex,
      aluminumPanelCount: payload.panelCount,
      aluminumSelectedPanelIndex: payload.selectedPanelIndex,
      aluminumLengthText: payload.length,
      aluminumHeightText: payload.height,
      aluminumPanelDrafts: payload.panelDrafts,
    );
  }
}

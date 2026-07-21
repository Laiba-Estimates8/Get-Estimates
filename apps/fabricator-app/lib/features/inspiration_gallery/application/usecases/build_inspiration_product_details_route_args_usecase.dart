import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';

class BuildInspirationProductDetailsRouteArgsUseCase {
  const BuildInspirationProductDetailsRouteArgsUseCase();

  InspirationProductDetailsRoutePayload call({
    required InspirationGalleryItem item,
    required InspirationGalleryRoutePayload routePayload,
    required InspirationGalleryRouteContext routeContext,
  }) {
    final windowEstimates = routePayload.windowEstimates;
    final flowKind = routePayload.flowKind;
    final flowLabel = routePayload.flowLabel ?? '';
    final materialType = routePayload.materialType;
    final homeownerEstimateName = routePayload.estimateName;
    final folderIconId = EstimateFolderIcons.resolvedIdFromArgumentsMap(
      routePayload.toArgumentsMap(),
    );
    final hideProductActions =
        (flowKind == null &&
            windowEstimates == null &&
            routeContext.wardrobeSubCategoryId.isEmpty &&
            routeContext.spaceRoomId.isEmpty &&
            routeContext.exteriorPlotId.isEmpty &&
            routeContext.ceilingRoomId.isEmpty &&
            flowLabel.isEmpty) ||
        flowKind == 'entranceDoor' ||
        flowKind == 'roomDoor' ||
        flowKind == 'kitchenWardrobe' ||
        flowKind == 'clothingWardrobe' ||
        flowKind == 'spaceDesigner';

    return InspirationProductDetailsRoutePayload(
      designId: item.id,
      productId: item.productId,
      title: item.title,
      previewImageUrl: item.imageUrl,
      fallbackImageUrl: item.fallbackImageUrl,
      galleryImageUrls: item.galleryImageUrls,
      description: item.description,
      descriptionHtml: item.descriptionHtml,
      displayTags: item.displayTags,
      windowEstimates: windowEstimates,
      materialType: materialType,
      isSafetyGrillsFlow: flowKind == 'safetyGrills',
      isMainGateFlow: flowKind == 'mainGate',
      flowKind: flowKind,
      flowLabel: flowLabel,
      railingsGrillsLine: routePayload.railingsGrillsLine,
      spaceRoomId: routeContext.spaceRoomId,
      exteriorPlotId: routeContext.exteriorPlotId,
      ceilingRoomId: routeContext.ceilingRoomId,
      wardrobeSubCategoryId: routeContext.wardrobeSubCategoryId,
      windowTypeId: routeContext.windowTypeId,
      windowPanelCount: routeContext.windowPanelCount,
      hideProductActions: hideProductActions,
      homeownerEstimateName: homeownerEstimateName?.trim().isEmpty ?? true
          ? null
          : homeownerEstimateName!.trim(),
      folderIconId: folderIconId,
      selectedWindowIndex: routePayload.selectedWindowIndex,
      panelCount: flowKind == 'aluminumPanel'
          ? (routePayload.panelCount ?? 1)
          : null,
      selectedPanelIndex: flowKind == 'aluminumPanel'
          ? (routePayload.selectedPanelIndex ?? 0)
          : null,
      panelDrafts: flowKind == 'aluminumPanel'
          ? routePayload.panelDrafts
          : const <Map<String, dynamic>>[],
      length: flowKind == 'aluminumPanel' ? (routePayload.length ?? '') : null,
      height: flowKind == 'aluminumPanel' ? (routePayload.height ?? '') : null,
    );
  }
}

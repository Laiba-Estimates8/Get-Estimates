import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';

class BuildInspirationGalleryRouteContextUseCase {
  const BuildInspirationGalleryRouteContextUseCase();

  InspirationGalleryRouteContext call(InspirationGalleryRoutePayload payload) {
    return InspirationGalleryRouteContext(
      flowKind: payload.flowKind ?? '',
      flowLabel: payload.flowLabel ?? '',
      spaceRoomId: payload.spaceRoomId,
      exteriorPlotId: payload.exteriorPlotId,
      ceilingRoomId: payload.ceilingRoomId,
      wardrobeSubCategoryId: payload.wardrobeSubCategoryId,
      railingsGrillsLine: payload.railingsGrillsLine,
      windowTypeId: payload.windowTypeId,
      windowMaterialType: payload.materialType,
      windowPanelCount: payload.windowPanelCount,
      windowEstimatesPresent:
          payload.windowEstimates != null &&
          payload.windowEstimates!.isNotEmpty,
    );
  }
}

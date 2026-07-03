import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';

class BuildInspirationProductDetailsRouteArgsUseCase {
  const BuildInspirationProductDetailsRouteArgsUseCase();

  Map<String, dynamic> call({
    required InspirationGalleryItem item,
    required Map<String, dynamic> routeArguments,
    required InspirationGalleryRouteContext routeContext,
  }) {
    final windowEstimates = routeArguments['windowEstimates'];
    final flowKind = RouteArgs.string(routeArguments, 'flowKind');
    final flowLabel = RouteArgs.string(routeArguments, 'flowLabel') ?? '';
    final materialType = RouteArgs.string(routeArguments, 'materialType') ?? '';
    final homeownerEstimateName = RouteArgs.string(
      routeArguments,
      'estimateName',
    );
    final folderIconId = EstimateFolderIcons.resolvedIdFromArgumentsMap(
      routeArguments,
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

    return <String, dynamic>{
      'designId': item.id,
      'productId': item.productId,
      'title': item.title,
      'previewImageUrl': item.imageUrl,
      'fallbackImageUrl': item.fallbackImageUrl,
      'galleryImageUrls': item.galleryImageUrls,
      'description': item.description,
      'displayTags': item.displayTags,
      'windowEstimates': windowEstimates,
      'materialType': materialType,
      'isSafetyGrillsFlow': flowKind == 'safetyGrills',
      'isMainGateFlow': flowKind == 'mainGate',
      'flowKind': flowKind,
      'flowLabel': flowLabel,
      'railingsGrillsLine': RouteArgs.string(
        routeArguments,
        'railingsGrillsLine',
      ),
      'spaceRoomId': routeContext.spaceRoomId,
      'exteriorPlotId': routeContext.exteriorPlotId,
      'ceilingRoomId': routeContext.ceilingRoomId,
      'wardrobeSubCategoryId': routeContext.wardrobeSubCategoryId,
      'windowTypeId': routeContext.windowTypeId,
      'windowPanelCount': routeContext.windowPanelCount,
      'hideProductActions': hideProductActions,
      if (homeownerEstimateName != null &&
          homeownerEstimateName.trim().isNotEmpty)
        'homeownerEstimateName': homeownerEstimateName.trim(),
      'folderIconId': folderIconId,
      'selectedWindowIndex':
          RouteArgs.intValue(routeArguments, 'selectedWindowIndex') ?? 0,
      if (flowKind == 'aluminumPanel') ...{
        'panelCount': RouteArgs.intValue(routeArguments, 'panelCount') ?? 1,
        'selectedPanelIndex':
            RouteArgs.intValue(routeArguments, 'selectedPanelIndex') ?? 0,
        'panelDrafts': routeArguments['panelDrafts'],
        'length': RouteArgs.string(routeArguments, 'length') ?? '',
        'height': RouteArgs.string(routeArguments, 'height') ?? '',
      },
    };
  }
}

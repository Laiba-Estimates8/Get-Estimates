import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';

class BuildInspirationGalleryRouteContextUseCase {
  const BuildInspirationGalleryRouteContextUseCase();

  InspirationGalleryRouteContext call(Map<String, dynamic> args) {
    final windowEstimates = args['windowEstimates'];
    return InspirationGalleryRouteContext(
      flowKind: RouteArgs.string(args, 'flowKind') ?? '',
      flowLabel: RouteArgs.string(args, 'flowLabel') ?? '',
      spaceRoomId: RouteArgs.string(args, 'spaceRoomId') ?? '',
      exteriorPlotId: RouteArgs.string(args, 'exteriorPlotId') ?? '',
      ceilingRoomId: RouteArgs.string(args, 'ceilingRoomId') ?? '',
      wardrobeSubCategoryId:
          RouteArgs.string(args, 'wardrobeSubCategoryId') ?? '',
      railingsGrillsLine: RouteArgs.string(args, 'railingsGrillsLine') ?? '',
      windowTypeId: RouteArgs.string(args, 'windowTypeId') ?? '',
      windowMaterialType: RouteArgs.string(args, 'materialType') ?? '',
      windowPanelCount: RouteArgs.intValue(args, 'windowPanelCount') ?? 0,
      windowEstimatesPresent:
          windowEstimates is List && windowEstimates.isNotEmpty,
    );
  }
}

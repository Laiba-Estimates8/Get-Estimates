import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_product_details.dart';

class BuildInspirationProductDetailsUseCase {
  const BuildInspirationProductDetailsUseCase();

  InspirationProductDetails call(Map<String, dynamic> args) {
    final rawAlDrafts = args['panelDrafts'];
    final aluminumPanelDrafts = <Map<String, dynamic>>[];
    if (rawAlDrafts is List) {
      for (final entry in rawAlDrafts) {
        if (entry is Map) {
          aluminumPanelDrafts.add(Map<String, dynamic>.from(entry));
        }
      }
    }

    return InspirationProductDetails(
      designId: RouteArgs.string(args, 'designId') ?? 'metallic-silver-gate',
      title: RouteArgs.string(args, 'title') ?? 'Metallic Silver Gate',
      productId: RouteArgs.string(args, 'productId'),
      windowEstimates: RouteArgs.list(args, 'windowEstimates'),
      previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
      previewImageUrl: RouteArgs.string(args, 'previewImageUrl'),
      fallbackImageUrl: RouteArgs.string(args, 'fallbackImageUrl') ?? '',
      galleryImageUrls: (RouteArgs.list(args, 'galleryImageUrls') ?? const [])
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false),
      description: RouteArgs.string(args, 'description') ?? '',
      displayTags: (RouteArgs.list(args, 'displayTags') ?? const [])
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false),
      materialType: RouteArgs.string(args, 'materialType') ?? 'UPVC',
      isSafetyGrillsFlow:
          RouteArgs.boolValue(args, 'isSafetyGrillsFlow') ?? false,
      isMainGateFlow: RouteArgs.boolValue(args, 'isMainGateFlow') ?? false,
      flowKind: RouteArgs.string(args, 'flowKind'),
      flowLabel: RouteArgs.string(args, 'flowLabel'),
      hideActionButtons:
          RouteArgs.boolValue(args, 'hideProductActions') ?? false,
      selectedWindowIndexForGallery:
          RouteArgs.intValue(args, 'selectedWindowIndex') ?? 0,
      aluminumPanelCount: RouteArgs.intValue(args, 'panelCount'),
      aluminumSelectedPanelIndex: RouteArgs.intValue(
        args,
        'selectedPanelIndex',
      ),
      aluminumLengthText: RouteArgs.string(args, 'length'),
      aluminumHeightText: RouteArgs.string(args, 'height'),
      aluminumPanelDrafts: aluminumPanelDrafts,
    );
  }
}

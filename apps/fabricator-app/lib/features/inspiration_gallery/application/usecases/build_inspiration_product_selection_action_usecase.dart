import 'package:app/core/router/app_router.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_product_details.dart';

class BuildInspirationProductSelectionActionUseCase {
  const BuildInspirationProductSelectionActionUseCase();

  InspirationProductSelectionAction call(InspirationProductDetails details) {
    if (details.isSafetyGrillsFlow || details.isMainGateFlow) {
      return InspirationProductSelectionAction(
        routeName: AppRouter.fabricatorSafetyGrillsDimensions,
        arguments: {
          'designId': details.designId,
          'title': details.title,
          'previewImageAsset':
              details.previewImageUrl ?? details.previewImageAsset,
          'flowKind': details.isMainGateFlow ? 'mainGate' : 'safetyGrills',
          'flowLabel': details.flowLabel,
          'productId': details.productId,
        },
      );
    }
    if (details.flowKind == 'aluminumPanel') {
      return InspirationProductSelectionAction(
        routeName: AppRouter.fabricatorAluminumPanelsSummary,
        arguments: {
          'designId': details.designId,
          'title': details.title,
          'previewImageAsset':
              details.previewImageUrl ?? details.previewImageAsset,
          'flowLabel': details.flowLabel ?? 'Aluminum Panels',
          'productId': details.productId,
          'length': details.aluminumLengthText,
          'height': details.aluminumHeightText,
          'panelCount': details.aluminumPanelCount ?? 1,
        },
      );
    }
    return InspirationProductSelectionAction(
      routeName: AppRouter.fabricatorWindowEstimateSummary,
      arguments: {
        'designId': details.designId,
        'title': details.title,
        'windowEstimates': details.windowEstimates,
        'previewImageAsset': details.previewImageAsset,
        'materialType': details.materialType,
      },
    );
  }
}

class InspirationProductSelectionAction {
  const InspirationProductSelectionAction({
    required this.routeName,
    required this.arguments,
  });

  final String routeName;
  final Map<String, dynamic> arguments;
}

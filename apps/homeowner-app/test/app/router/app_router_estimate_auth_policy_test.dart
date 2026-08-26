import 'package:app/app/router/app_router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all homeowner estimation stages require authentication', () {
    const estimateRoutes = <String>[
      AppRouter.homeOwnerLetsCalculate,
      AppRouter.homeOwnerLetsCalculateDoorsGate,
      AppRouter.homeOwnerWardrobePanels,
      AppRouter.homeOwnerAluminumPanels,
      AppRouter.homeOwnerAluminumPanelsDetails,
      AppRouter.homeOwnerAluminumPanelsDesign,
      AppRouter.homeOwnerAluminumPanelsSummary,
      AppRouter.homeOwnerExteriorPlotSizes,
      AppRouter.homeOwnerCeilings,
      AppRouter.homeOwnerCeilingsDimensions,
      AppRouter.homeOwnerSafetyGrills,
      AppRouter.homeOwnerSafetyGrillsDimensions,
      AppRouter.homeOwnerSafetyGrillsEstimate,
      AppRouter.homeOwnerMainGateEstimate,
      AppRouter.homeOwnerCeilingsEstimate,
      AppRouter.homeOwnerWindowEstimate,
      AppRouter.homeOwnerWindowEstimateDetails,
      AppRouter.homeOwnerWindowEstimateType,
      AppRouter.homeOwnerWindowEstimateSummary,
      AppRouter.homeOwnerEstimatePreview,
    ];

    for (final route in estimateRoutes) {
      expect(
        AppRouter.requiresAuthenticationForEstimateRoute(route),
        isTrue,
        reason: '$route must not be available to a guest',
      );
    }
  });

  test('public browsing routes do not trigger the estimate login gate', () {
    const publicRoutes = <String>[
      AppRouter.homeOwnerInterface,
      AppRouter.homeOwnerInspirationGallery,
      AppRouter.homeOwnerInspirationProductDetails,
      AppRouter.homeOwnerArPlacement,
    ];

    for (final route in publicRoutes) {
      expect(
        AppRouter.requiresAuthenticationForEstimateRoute(route),
        isFalse,
        reason: '$route should remain available for design browsing',
      );
    }
  });
}

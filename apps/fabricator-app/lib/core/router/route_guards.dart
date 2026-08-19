import 'package:app/core/router/route_names.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:go_router/go_router.dart';

class AppRouteGuards {
  const AppRouteGuards._();

  static const Set<String> publicRoutes = {
    RouteNames.splash,
    RouteNames.onboardingTwo,
    RouteNames.roleSelection,
    RouteNames.architectWorkspace,
    RouteNames.architectDashboard,
    RouteNames.architectProjects,
    RouteNames.architectProfile,
    RouteNames.loginSignupOne,
    RouteNames.loginSignupSixSignIn,
    RouteNames.architectVerification,
    RouteNames.architectApprovalPending,
    RouteNames.resetPassword,
    RouteNames.fabricatorInterface,
    RouteNames.fabricatorInspirationGallery,
    RouteNames.fabricatorInspirationProductDetails,
    RouteNames.fabricatorFullScreenImageGallery,
    RouteNames.fabricatorHelp,
  };

  static const Set<String> verificationRoutes = {
    RouteNames.fabricatorVerification,
    RouteNames.fabricatorApprovalPending,
  };

  static const Set<String> disabledRoutes = {
    RouteNames.fabricatorLetsCalculate,
    RouteNames.fabricatorLetsCalculateDoorsGate,
    RouteNames.fabricatorWardrobePanels,
    RouteNames.fabricatorAluminumPanels,
    RouteNames.fabricatorAluminumPanelsDetails,
    RouteNames.fabricatorAluminumPanelsDesign,
    RouteNames.fabricatorAluminumPanelsSummary,
    RouteNames.fabricatorSpaceDesigner,
    RouteNames.fabricatorSafetyGrills,
    RouteNames.fabricatorSafetyGrillsStyle,
    RouteNames.fabricatorSafetyGrillsDimensions,
    RouteNames.fabricatorSafetyGrillsEstimate,
    RouteNames.fabricatorMainGateEstimate,
    RouteNames.fabricatorWindowEstimate,
    RouteNames.fabricatorWindowEstimateDetails,
    RouteNames.fabricatorWindowEstimateType,
    RouteNames.fabricatorWindowEstimateSummary,
  };

  static bool isPublic(String location) {
    if (location.startsWith('/public/fabricator/')) return true;
    return publicRoutes.contains(location);
  }

  static String? redirect(GoRouterState state, {required bool isReady}) {
    if (!isReady) {
      return null;
    }
    if (disabledRoutes.contains(state.matchedLocation)) {
      return LocalStorageService.instance.selectedAuthRole == 'architect'
          ? RouteNames.roleSelection
          : RouteNames.fabricatorInterface;
    }
    return null;
  }
}

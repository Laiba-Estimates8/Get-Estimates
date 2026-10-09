import 'package:app/app/debug/test_watermark_screen.dart';
import 'package:app/features/estimates/saved_estimates/presentation/pages/admin_estimate_detail_page.dart';
import 'package:app/features/estimates/shared/domain/entities/admin_estimate_snapshot.dart';
import 'package:app/app/app_navigator.dart';
import 'package:app/app/startup/splash_page.dart';
import 'package:app/features/onboarding/presentation/pages/onboarding_page_two.dart';
import 'package:app/features/onboarding/presentation/pages/onboarding_page_three.dart';
import 'package:app/features/build_boards/presentation/pages/homeowner_build_boards_page.dart';
import 'package:app/features/build_boards/presentation/pages/homeowner_build_categories_page.dart';
import 'package:app/features/build_boards/domain/entities/build_board.dart';
import 'package:app/features/fabricator_hub/presentation/pages/fabricator_interface_page.dart';
import 'package:app/features/estimates/main_gate/presentation/pages/homeowner_lets_calculate_page.dart';
import 'package:app/features/estimates/main_gate/presentation/pages/homeowner_lets_calculate_doors_gate_page.dart';
import 'package:app/features/estimates/wardrobe_panels/presentation/pages/homeowner_wardrobe_panels_page.dart';
import 'package:app/features/estimates/aluminum_panels/presentation/pages/homeowner_aluminum_panels_page.dart';
import 'package:app/features/estimates/aluminum_panels/presentation/pages/homeowner_aluminum_panels_details_page.dart';
import 'package:app/features/estimates/aluminum_panels/presentation/pages/homeowner_aluminum_panels_design_page.dart';
import 'package:app/features/estimates/aluminum_panels/presentation/pages/homeowner_aluminum_panels_summary_page.dart';
import 'package:app/features/space_designer/presentation/pages/home_owner_space_designer_page.dart';
import 'package:app/features/estimates/main_gate/presentation/pages/homeowner_exterior_plot_sizes_page.dart';
import 'package:app/features/estimates/ceilings/presentation/pages/homeowner_ceilings_page.dart';
import 'package:app/features/estimates/ceilings/presentation/pages/homeowner_ceilings_dimensions_page.dart';
import 'package:app/features/estimates/safety_grills/presentation/pages/homeowner_safety_grills_dimensions_page.dart';
import 'package:app/features/estimates/safety_grills/presentation/pages/homeowner_safety_grills_page.dart';
import 'package:app/features/estimates/safety_grills/presentation/pages/homeowner_safety_grills_estimate_page.dart';
import 'package:app/features/estimates/main_gate/presentation/pages/homeowner_main_gate_estimate_page.dart';
import 'package:app/features/estimates/ceilings/presentation/pages/homeowner_ceilings_estimate_page.dart';
import 'package:app/features/inspiration_gallery/presentation/pages/home_owner_inspiration_gallery_page.dart';
import 'package:app/features/inspiration_gallery/presentation/pages/home_owner_inspiration_product_details_page.dart';
import 'package:app/features/ar/presentation/pages/homeowner_ar_placement_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/homeowner_visualize_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/homeowner_window_estimate_details_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/homeowner_window_estimate_type_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/homeowner_window_estimate_summary_page.dart';
import 'package:app/features/estimates/preview/presentation/pages/homeowner_estimate_preview_page.dart';
import 'package:app/features/notifications/presentation/pages/homeowner_notification_page.dart';
import 'package:app/app/router/homeowner_shell_route_names.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_main_shell.dart';
import 'package:app/features/profile/presentation/pages/homeowner_edit_profile_page.dart';
import 'package:app/features/profile/presentation/pages/homeowner_my_profile_page.dart';
import 'package:app/features/subscription/presentation/pages/homeowner_subscription_plans_page.dart';
import 'package:app/features/help/presentation/pages/home_owner_help_page.dart';
import 'package:app/features/ai_chat/presentation/pages/home_owner_ai_chat_page.dart';
import 'package:app/features/messaging/presentation/pages/homeowner_live_chat_page.dart';
import 'package:app/features/messaging/presentation/pages/homeowner_chat_threads_page.dart';
import 'package:app/features/messaging/presentation/pages/homeowner_architect_chat_page.dart';
import 'package:app/features/messaging/presentation/pages/homeowner_public_fabricator_chat_page.dart';
import 'package:app/features/checkout/presentation/pages/homeowner_checkout_page.dart';
import 'package:app/features/checkout/presentation/pages/homeowner_checkout_payment_proof_page.dart';
import 'package:app/features/bid_projects/presentation/pages/homeowner_project_bids_page.dart';
import 'package:app/features/bid_projects/presentation/pages/homeowner_bid_vendor_chat_page.dart';
import 'package:app/features/profile/presentation/pages/fabricator_profile_page.dart';
import 'package:app/features/profile/presentation/pages/fabricator_past_project_details_page.dart';
import 'package:app/features/profile/presentation/pages/homeowner_verified_fabricators_page.dart';
import 'package:app/features/architects/presentation/pages/homeowner_architect_profile_page.dart';
import 'package:app/features/architects/presentation/pages/homeowner_designers_page.dart';
import 'package:app/features/architects/presentation/pages/homeowner_architect_inquiry_page.dart';
import 'package:app/features/architects/presentation/pages/homeowner_portfolio_pdf_viewer_page.dart';
import 'package:app/features/shell/presentation/widgets/homeowner_protected_route_gate.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/app/router/home_owner_saved_tab.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/logging/route_logging.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:flutter/foundation.dart';
import 'package:app/features/layout_plans/layout_plans_feature.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  static const homeOwnerLayoutPlans = '/role/home-owner/layout-plans';
  static const homeOwnerAdminEstimate = '/homeowner/admin-estimate';
  static const splash = '/';
  static const testWatermark = '/debug/test-watermark';
  static const onboardingTwo = '/onboarding-2';
  static const onboardingThree = '/onboarding-3';
  static const homeOwnerInterface = HomeownerShellRouteNames.home;
  static const homeOwnerLetsCalculate = '/role/home-owner/page-2';
  static const homeOwnerLetsCalculateDoorsGate =
      '/role/home-owner/page-2-doors-gate';
  static const homeOwnerWardrobePanels =
      '/role/home-owner/page-2-wardrobe-panels';
  static const homeOwnerAluminumPanels =
      '/role/home-owner/page-2-aluminum-panels';
  static const homeOwnerAluminumPanelsDetails =
      '/role/home-owner/page-2-aluminum-panels-details';
  static const homeOwnerAluminumPanelsDesign =
      '/role/home-owner/page-2-aluminum-panels-design';
  static const homeOwnerAluminumPanelsSummary =
      '/role/home-owner/page-2-aluminum-panels-summary';
  static const homeOwnerSpaceDesigner =
      '/role/home-owner/page-2-space-designer';
  static const homeOwnerExteriorPlotSizes =
      '/role/home-owner/page-2-exterior-plot-sizes';
  static const homeOwnerCeilings = '/role/home-owner/page-2-ceilings';
  static const homeOwnerCeilingsDimensions =
      '/role/home-owner/page-2-ceilings-dimensions';
  static const homeOwnerSafetyGrills = '/role/home-owner/page-2-safety-grills';
  static const homeOwnerSafetyGrillsDimensions =
      '/role/home-owner/page-2-safety-grills-dimensions';
  static const homeOwnerSafetyGrillsEstimate =
      '/role/home-owner/page-2-safety-grills-estimate';
  static const homeOwnerMainGateEstimate =
      '/role/home-owner/page-2-main-gate-estimate';
  static const homeOwnerCeilingsEstimate =
      '/role/home-owner/page-2-ceilings-estimate';
  static const homeOwnerInspirationGallery =
      '/role/home-owner/page-2-inspiration-gallery';
  static const homeOwnerInspirationProductDetails =
      '/role/home-owner/page-2-inspiration-product-details';
  static const homeOwnerArPlacement = '/role/home-owner/page-2-ar-placement';
  static const homeOwnerBuildBoards = '/role/home-owner/build-boards';
  static const homeOwnerBuildCategories =
      '/role/home-owner/build-boards/categories';
  static const homeOwnerBuildCategoryFolder =
      '/role/home-owner/build-boards/category-folder';
  static const homeOwnerWindowEstimate =
      '/role/home-owner/page-2-window-estimate';
  static const homeOwnerWindowEstimateDetails =
      '/role/home-owner/page-2-window-estimate-details';
  static const homeOwnerWindowEstimateType =
      '/role/home-owner/page-2-window-estimate-type';
  static const homeOwnerWindowEstimateSummary =
      '/role/home-owner/page-2-window-estimate-summary';
  static const homeOwnerEstimatePreview = '/role/home-owner/estimates/preview';
  static const homeOwnerNotification = '/role/home-owner/notification';
  static const homeOwnerEstimates = HomeownerShellRouteNames.saved;
  static const homeOwnerProjects = HomeownerShellRouteNames.projects;
  static const homeOwnerProfile = HomeownerShellRouteNames.profile;

  /// Arguments key when opening profile via [pushReplacementNamed] so back restores the prior tab.
  static const String homeOwnerProfilePopRouteKey =
      HomeownerShellRouteNames.profilePopRouteKey;

  static const homeOwnerMyProfile = '/role/home-owner/profile/my-profile';
  static const homeOwnerEditProfile = '/role/home-owner/profile/edit';
  static const homeOwnerSubscriptionPlans =
      '/role/home-owner/profile/subscription';
  static const homeOwnerHelp = '/role/home-owner/help';
  static const homeOwnerAiChat = '/role/home-owner/help/ai-chat';
  static const homeOwnerLiveChat = '/role/home-owner/help/live-chat';
  static const homeOwnerChatThreads = '/role/home-owner/messages';
  static const homeOwnerArchitectChat = '/role/home-owner/messages/architect';
  static const homeOwnerProjectBids = '/role/home-owner/projects/bids';
  static const homeOwnerBidVendorChat =
      '/role/home-owner/projects/bids/vendor-chat';
  static const homeOwnerFabricatorProfile =
      '/role/home-owner/fabricators/profile';
  static const homeOwnerArchitectProfile =
      '/role/home-owner/architects/profile';
  static const homeOwnerDesigners = '/role/home-owner/designers';
  static const homeOwnerArchitectInquiry =
      '/role/home-owner/architects/inquiry';
  static const homeOwnerPortfolioPdfViewer =
      '/role/home-owner/architects/portfolio-pdf';
  static const homeOwnerVerifiedFabricators =
      '/role/home-owner/fabricators/verified';
  static const homeOwnerFabricatorPastProjectDetails =
      '/role/home-owner/fabricators/past-project';
  static const homeOwnerFabricatorPublicChat =
      '/role/home-owner/fabricators/chat';
  static const _legacyHomeOwnerFabricatorProfile =
      '/role/home-owner/projects/bids/fabricator-profile';
  static const homeOwnerCheckout = '/role/home-owner/checkout';
  static const homeOwnerCheckoutPaymentProof =
      '/role/home-owner/checkout/payment-proof';
  static const fabricatorInterface = '/role/fabricator';
  static const fabricatorMainGate = '/role/fabricator/main-gate';
  static const fabricatorWindowsEstimate = '/role/fabricator/windows-estimate';
  static const fabricatorSafetyGrills = '/role/fabricator/safety-grills';
  static const fabricatorWardrobePanels = '/role/fabricator/wardrobe-panels';

  static const Set<String> _estimateRoutesRequiringAuthentication = {
    homeOwnerAdminEstimate,
    homeOwnerLetsCalculate,
    homeOwnerLetsCalculateDoorsGate,
    homeOwnerWardrobePanels,
    homeOwnerAluminumPanels,
    homeOwnerAluminumPanelsDetails,
    homeOwnerAluminumPanelsDesign,
    homeOwnerAluminumPanelsSummary,
    homeOwnerExteriorPlotSizes,
    homeOwnerCeilings,
    homeOwnerCeilingsDimensions,
    homeOwnerSafetyGrills,
    homeOwnerSafetyGrillsDimensions,
    homeOwnerSafetyGrillsEstimate,
    homeOwnerMainGateEstimate,
    homeOwnerCeilingsEstimate,
    homeOwnerWindowEstimate,
    homeOwnerWindowEstimateDetails,
    homeOwnerWindowEstimateType,
    homeOwnerWindowEstimateSummary,
    homeOwnerEstimatePreview,
  };

  /// Inspiration browsing remains public, but every calculator, dimensions,
  /// configuration, summary, preview, and direct estimate deep link is gated.
  static bool requiresAuthenticationForEstimateRoute(String routeName) =>
      _estimateRoutesRequiringAuthentication.contains(routeName);

  /// No transition: next route is shown on the first frame (instant).
  static const _transitionDuration = Duration.zero;
  static final HomeownerRouteLoggingCoordinator _routeLogging =
      HomeownerRouteLoggingCoordinator.instance;
  static final NavigatorObserver _routeLoggingObserver = _routeLogging
      .buildObserver();
  static final GlobalKey<NavigatorState> _rootNavigatorKey = AppNavigator.key;

  static List<NavigatorObserver> get navigatorObservers => <NavigatorObserver>[
    _routeLoggingObserver,
  ];

  static void go(BuildContext context, String routeName, {Object? arguments}) {
    final routeArguments = _routeArgumentsWithTraceId(arguments);
    final traceId = _traceIdFromNavigationArguments(routeArguments);
    HomeownerLogger.activateTrace(traceId);
    HomeownerLogger.info('navigation_go_request', <String, Object?>{
      'feature': inferHomeownerFeatureFromPath(routeName),
      'route': routeName,
      'traceId': traceId,
      'targetRoute': routeName,
      'fromRoute': HomeownerRouteLoggingCoordinator.debugCurrentRoutePath,
      'hasArguments': routeArguments != null,
      if (routeArguments != null)
        'argumentsType': routeArguments.runtimeType.toString(),
    });
    GoRouter.of(context).go(routeName, extra: routeArguments);
  }

  static Future<T?> push<T extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) async {
    final routeArguments = _routeArgumentsWithTraceId(arguments);
    final traceId = _traceIdFromNavigationArguments(routeArguments);
    HomeownerLogger.activateTrace(traceId);
    HomeownerLogger.info('navigation_push_request', <String, Object?>{
      'feature': inferHomeownerFeatureFromPath(routeName),
      'route': routeName,
      'traceId': traceId,
      'targetRoute': routeName,
      'fromRoute': HomeownerRouteLoggingCoordinator.debugCurrentRoutePath,
      'hasArguments': routeArguments != null,
      if (routeArguments != null)
        'argumentsType': routeArguments.runtimeType.toString(),
    });
    final result = await GoRouter.of(
      context,
    ).push<T>(routeName, extra: routeArguments);
    HomeownerLogger.info('navigation_push_complete', <String, Object?>{
      'feature': inferHomeownerFeatureFromPath(routeName),
      'route': routeName,
      'traceId': traceId,
      'targetRoute': routeName,
      'returnedNull': result == null,
      if (result != null) 'resultType': result.runtimeType.toString(),
    });
    return result;
  }

  static GoRouter buildRouter({String initialLocation = splash}) {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: _normalizeLocation(initialLocation),
      observers: <NavigatorObserver>[_routeLoggingObserver],
      routes: <RouteBase>[
        GoRoute(
          path: splash,
          name: splash,
          pageBuilder: (context, state) => _pageForState(state),
        ),
        GoRoute(
          path: '/:legacyPath(.*)',
          name: 'homeowner-legacy-route',
          pageBuilder: (context, state) => _pageForState(state),
        ),
      ],
    );
  }

  static CustomTransitionPage<void> _pageForState(GoRouterState state) {
    final routeName = _legacyRouteNameFromUri(state.uri);
    final routeArguments = _routeArgumentsWithTraceId(state.extra);
    final settings = RouteSettings(name: routeName, arguments: routeArguments);
    final routeChild = _buildRouteChild(routeName, routeArguments);
    final accessControlledChild =
        requiresAuthenticationForEstimateRoute(routeName)
        ? _protectedHomeownerRoute(
            routeName: routeName,
            arguments: routeArguments,
            message:
                'Log in to create, calculate, or open a homeowner estimate.',
            child: routeChild,
          )
        : routeChild;
    final logState = _routeLogging.startRoute(
      settings,
      explicitPath: routeName,
      traceSource: routeArguments,
    );
    return CustomTransitionPage<void>(
      key: state.pageKey,
      name: routeName,
      arguments: routeArguments,
      transitionDuration: _transitionDuration,
      reverseTransitionDuration: _transitionDuration,
      child: wrapHomeownerLoggedChild(
        coordinator: _routeLogging,
        logState: logState,
        child: accessControlledChild,
      ),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          child,
    );
  }

  static Object? _routeArgumentsWithTraceId(Object? arguments) {
    final traceId = (arguments is Map ? arguments['traceId'] : null)
        ?.toString()
        .trim();
    final effectiveTraceId = traceId == null || traceId.isEmpty
        ? HomeownerLogger.traceId('route')
        : traceId;
    if (arguments is Map) {
      return <String, dynamic>{...arguments, 'traceId': effectiveTraceId};
    }
    if (arguments != null) {
      return arguments;
    }
    return <String, dynamic>{'traceId': effectiveTraceId};
  }

  static String _traceIdFromNavigationArguments(Object? arguments) {
    final traceId = (arguments is Map ? arguments['traceId'] : null)
        ?.toString()
        .trim();
    if (traceId != null && traceId.isNotEmpty) {
      return traceId;
    }
    return HomeownerLogger.activeTraceId ??
        HomeownerLogger.ensureTraceId('nav');
  }

  static String _normalizeLocation(String location) {
    final trimmed = location.trim();
    if (trimmed.isEmpty) return splash;
    return trimmed.startsWith('/') ? trimmed : '/$trimmed';
  }

  static String _legacyRouteNameFromUri(Uri uri) {
    final path = uri.path.trim();
    if (path.isEmpty) return splash;
    return path;
  }

  static PageRouteBuilder<T> _buildRoute<T>({
    required Widget child,
    required RouteSettings settings,
  }) {
    final logState = _routeLogging.startRoute(settings);
    return HomeownerLoggedPageRoute<T>(
      logState: logState,
      coordinator: _routeLogging,
      child: child,
      settings: settings,
      transitionDuration: _transitionDuration,
    );
  }

  static PageRouteBuilder<T> buildDefaultRoute<T>({
    required Widget child,
    RouteSettings? settings,
  }) {
    return _buildRoute<T>(
      child: child,
      settings: settings ?? const RouteSettings(),
    );
  }

  static Widget _protectedHomeownerRoute({
    required Widget child,
    required String routeName,
    Object? arguments,
    String fallbackRouteName = homeOwnerInterface,
    String message = 'Enter your phone number to continue with OTP.',
  }) {
    if (!HomeownerAuthGate.isAuthenticated) {
      _routeLogging.logBlockedRoute(
        routeName: routeName,
        fallbackRouteName: fallbackRouteName,
        arguments: arguments,
        message: message,
      );
    }
    return HomeownerProtectedRouteGate(
      routeName: routeName,
      routeArguments: RouteArgs.fromObject(arguments),
      fallbackRouteName: fallbackRouteName,
      message: message,
      child: child,
    );
  }

  static Widget _buildRouteChild(String routeName, Object? arguments) {
    logOnGenerateRouteStart(routeName);
    switch (routeName) {
      case splash:
        return const SplashPage();
      case testWatermark:
        if (!kDebugMode) {
          return const SplashPage();
        }
        return const TestWatermarkScreen();
      case onboardingTwo:
        return const OnboardingPageTwo();
      case onboardingThree:
        return const OnboardingPageThree();
      case homeOwnerInterface:
        return const HomeOwnerMainShell(initialTabIndex: 0);
      case homeOwnerLetsCalculate:
        return const HomeOwnerLetsCalculatePage();
      case homeOwnerLetsCalculateDoorsGate:
        return const HomeOwnerLetsCalculateDoorsGatePage();
      case homeOwnerWardrobePanels:
        return const HomeOwnerWardrobePanelsPage();
      case homeOwnerAluminumPanels:
        return const HomeOwnerAluminumPanelsPage();
      case homeOwnerAluminumPanelsDetails:
        return const HomeOwnerAluminumPanelsDetailsPage();
      case homeOwnerAluminumPanelsDesign:
        return const HomeOwnerAluminumPanelsDesignPage();
      case homeOwnerAluminumPanelsSummary:
        final args = RouteArgs.fromObject(arguments);
        return HomeOwnerAluminumPanelsSummaryPage(
          designId:
              RouteArgs.string(args, 'designId') ?? 'aluminum-panel-design',
          title: RouteArgs.string(args, 'title') ?? 'Aluminum Panel Design',
          previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
          previewImageUrl: RouteArgs.string(args, 'previewImageUrl'),
          previewImageAssets: RouteArgs.stringList(args, 'previewImageAssets'),
          flowLabel: RouteArgs.string(args, 'flowLabel') ?? 'Aluminum Panels',
          lengthText: RouteArgs.string(args, 'length') ?? '0',
          heightText: RouteArgs.string(args, 'height') ?? '0',
          viewingSavedEstimate:
              RouteArgs.boolValue(args, 'viewingSavedEstimate') ?? false,
          savedEstimateFirestoreDocId: RouteArgs.string(
            args,
            'savedEstimateFirestoreDocId',
          ),
        );
      case homeOwnerSpaceDesigner:
        return const HomeOwnerSpaceDesignerPage();
      case homeOwnerExteriorPlotSizes:
        return const HomeOwnerExteriorPlotSizesPage();
      case homeOwnerLayoutPlans:
        return LayoutPlansFeature(
          claimGuestDraft:
              RouteArgs.boolValue(
                RouteArgs.fromObject(arguments),
                'claimGuestDraft',
              ) ??
              false,
        );
      case homeOwnerCeilings:
        final args = RouteArgs.fromObject(arguments);
        return HomeOwnerCeilingsPage(
          boardEstimateMode:
              RouteArgs.boolValue(args, 'boardEstimateMode') ?? false,
          boardEstimateId: RouteArgs.string(args, 'boardEstimateId'),
        );
      case homeOwnerSafetyGrills:
        return const HomeOwnerSafetyGrillsPage();
      case homeOwnerSafetyGrillsDimensions:
        return const HomeOwnerSafetyGrillsDimensionsPage();
      case homeOwnerCeilingsDimensions:
        return const HomeOwnerCeilingsDimensionsPage();
      case homeOwnerSafetyGrillsEstimate:
        final args = RouteArgs.fromObject(arguments);
        return HomeOwnerSafetyGrillsEstimatePage(
          estimateName:
              RouteArgs.string(args, 'estimateName') ?? 'Railings & Grills',
          lengthText: RouteArgs.string(args, 'length') ?? '0',
          heightText: RouteArgs.string(args, 'height') ?? '0',
          previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
          previewImageAssets: RouteArgs.stringList(args, 'previewImageAssets'),
          flowKind: RouteArgs.string(args, 'flowKind'),
          flowLabel: RouteArgs.string(args, 'flowLabel'),
          materialPricePerSqft: RouteArgs.doubleValue(
            args,
            'materialPricePerSqft',
          ),
          productId: RouteArgs.string(args, 'productId'),
          inspirationDesignId: RouteArgs.string(args, 'inspirationDesignId'),
          productDescription: RouteArgs.string(args, 'productDescription'),
          estimateSessionId: RouteArgs.intValue(args, 'estimateSessionId'),
          estimateDesignId: RouteArgs.string(args, 'estimateDesignId'),
          folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          viewingSavedEstimate:
              RouteArgs.boolValue(args, 'viewingSavedEstimate') ?? false,
          savedEstimateFirestoreDocId: RouteArgs.string(
            args,
            'savedEstimateFirestoreDocId',
          ),
          boardEstimateMode:
              RouteArgs.boolValue(args, 'boardEstimateMode') ?? false,
        );
      case homeOwnerAdminEstimate:
        return AdminEstimateDetailPage(
          estimate: AdminEstimateSnapshot.fromMap(
            RouteArgs.fromObject(arguments),
          ),
        );
      case homeOwnerMainGateEstimate:
        final args = RouteArgs.fromObject(arguments);
        final estimateDesignId = RouteArgs.string(args, 'estimateDesignId');
        final boardEstimateMode =
            RouteArgs.boolValue(args, 'boardEstimateMode') == true ||
            (estimateDesignId?.startsWith('board-estimate-') ?? false);
        return HomeOwnerMainGateEstimatePage(
          estimateName: RouteArgs.string(args, 'estimateName') ?? 'Main Gate',
          lengthText: RouteArgs.string(args, 'length') ?? '0',
          heightText: RouteArgs.string(args, 'height') ?? '0',
          pillarOption:
              RouteArgs.string(args, 'pillarOption') ?? 'Without MS Pillar',
          automaticGate: RouteArgs.boolValue(args, 'automaticGate') ?? false,
          previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
          previewImageAssets: RouteArgs.stringList(args, 'previewImageAssets'),
          flowLabel: RouteArgs.string(args, 'flowLabel'),
          materialPricePerSqft: RouteArgs.doubleValue(
            args,
            'materialPricePerSqft',
          ),
          productId: RouteArgs.string(args, 'productId'),
          inspirationDesignId: RouteArgs.string(args, 'inspirationDesignId'),
          productDescription: RouteArgs.string(args, 'productDescription'),
          estimateSessionId: RouteArgs.intValue(args, 'estimateSessionId'),
          estimateDesignId: estimateDesignId,
          folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          viewingSavedEstimate:
              RouteArgs.boolValue(args, 'viewingSavedEstimate') ?? false,
          savedEstimateFirestoreDocId: RouteArgs.string(
            args,
            'savedEstimateFirestoreDocId',
          ),
          boardEstimateMode: boardEstimateMode,
        );
      case homeOwnerCeilingsEstimate:
        final args = RouteArgs.fromObject(arguments);
        return HomeOwnerCeilingsEstimatePage(
          estimateName: RouteArgs.string(args, 'estimateName') ?? 'Ceilings',
          lengthText: RouteArgs.string(args, 'length') ?? '0',
          heightText: RouteArgs.string(args, 'height') ?? '0',
          previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
          previewImageAssets: RouteArgs.stringList(args, 'previewImageAssets'),
          flowLabel: RouteArgs.string(args, 'flowLabel'),
          ceilingRoomId: RouteArgs.string(args, 'ceilingRoomId'),
          materialPricePerSqft: RouteArgs.doubleValue(
            args,
            'materialPricePerSqft',
          ),
          productId: RouteArgs.string(args, 'productId'),
          inspirationDesignId: RouteArgs.string(args, 'inspirationDesignId'),
          productDescription: RouteArgs.string(args, 'productDescription'),
          estimateSessionId: RouteArgs.intValue(args, 'estimateSessionId'),
          estimateDesignId: RouteArgs.string(args, 'estimateDesignId'),
          folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          viewingSavedEstimate:
              RouteArgs.boolValue(args, 'viewingSavedEstimate') ?? false,
          savedEstimateFirestoreDocId: RouteArgs.string(
            args,
            'savedEstimateFirestoreDocId',
          ),
          boardEstimateMode:
              RouteArgs.boolValue(args, 'boardEstimateMode') ?? false,
        );
      case homeOwnerInspirationGallery:
        return const HomeOwnerInspirationGalleryPage();
      case homeOwnerInspirationProductDetails:
        return HomeOwnerInspirationProductDetailsPage(
          routeArguments: RouteArgs.fromObject(arguments),
        );
      case homeOwnerArPlacement:
        return HomeownerArPlacementPage(
          routeArguments: RouteArgs.fromObject(arguments),
        );
      case homeOwnerBuildBoards:
        return _protectedHomeownerRoute(
          routeName: homeOwnerBuildBoards,
          arguments: arguments,
          message: 'Enter your phone number to open your build boards.',
          child: const HomeownerBuildBoardsPage(),
        );
      case homeOwnerBuildCategories:
        final args = RouteArgs.fromObject(arguments);
        final mode = RouteArgs.string(args, 'mode') == 'renovation'
            ? HomeownerBuildCategoryMode.renovation
            : HomeownerBuildCategoryMode.build;
        return HomeownerBuildCategoriesPage(
          mode: mode,
          parentBoardTitle: RouteArgs.string(args, 'parentBoardTitle'),
          initialFolders: (args['initialFolders'] as List<dynamic>? ?? const [])
              .whereType<BuildBoardFolder>()
              .toList(growable: false),
          onFoldersChanged:
              args['onFoldersChanged'] as ValueChanged<List<BuildBoardFolder>>?,
        );
      case homeOwnerWindowEstimate:
        return const HomeOwnerWindowEstimatePage();
      case homeOwnerWindowEstimateDetails:
        return const HomeOwnerWindowEstimateDetailsPage();
      case homeOwnerWindowEstimateType:
        return const HomeOwnerWindowEstimateTypePage();
      case homeOwnerWindowEstimateSummary:
        final args = RouteArgs.fromObject(arguments);
        return HomeOwnerWindowEstimateSummaryPage(
          designId: RouteArgs.string(args, 'designId') ?? 'window-design',
          title: RouteArgs.string(args, 'title') ?? 'Window Design',
          windowEstimates: RouteArgs.list(args, 'windowEstimates'),
          previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
          previewImageAssets: RouteArgs.stringList(args, 'previewImageAssets'),
          materialType: RouteArgs.string(args, 'materialType') ?? 'Aluminum',
          folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          initialSelectedWindowIndex: RouteArgs.intValue(
            args,
            'selectedWindowIndex',
          ),
          viewingSavedEstimate:
              RouteArgs.boolValue(args, 'viewingSavedEstimate') ?? false,
          savedEstimateFirestoreDocId: RouteArgs.string(
            args,
            'savedEstimateFirestoreDocId',
          ),
          boardEstimateMode:
              RouteArgs.boolValue(args, 'boardEstimateMode') ?? false,
        );
      case homeOwnerEstimatePreview:
        final args = RouteArgs.fromObject(arguments);
        return HomeOwnerEstimatePreviewPage(
          designId: RouteArgs.string(args, 'designId') ?? 'window-design',
          title: RouteArgs.string(args, 'title') ?? 'Window Estimate',
          previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
          previewImageAssets: RouteArgs.stringList(args, 'previewImageAssets'),
          dateText: RouteArgs.string(args, 'dateText'),
        );
      case homeOwnerNotification:
        return _protectedHomeownerRoute(
          routeName: homeOwnerNotification,
          arguments: arguments,
          message:
              'Enter your phone number to view your homeowner notifications.',
          child: const HomeownerNotificationPage(),
        );
      case homeOwnerEstimates:
        final estArgs = RouteArgs.fromObject(arguments);
        return _protectedHomeownerRoute(
          routeName: homeOwnerEstimates,
          arguments: arguments,
          message:
              'Enter your phone number to open your saved estimates and synced items.',
          child: HomeOwnerMainShell(
            initialTabIndex: 1,
            highlightEstimateId: RouteArgs.string(
              estArgs,
              HomeownerShellRouteNames.estimateHighlightIdArg,
            ),
            initialSavedTab: parseHomeOwnerSavedTab(
              RouteArgs.string(estArgs, kHomeOwnerSavedTabArg),
            ),
          ),
        );
      case homeOwnerProjects:
        return _protectedHomeownerRoute(
          routeName: homeOwnerProjects,
          arguments: arguments,
          message: 'Enter your phone number to manage your homeowner projects.',
          child: const HomeOwnerMainShell(initialTabIndex: 2),
        );
      case homeOwnerProfile:
        return _protectedHomeownerRoute(
          routeName: homeOwnerProfile,
          arguments: arguments,
          message:
              'Enter your phone number to open profile, settings, and account tools.',
          child: const HomeOwnerMainShell(initialTabIndex: 3),
        );
      case homeOwnerEditProfile:
        return _protectedHomeownerRoute(
          routeName: homeOwnerEditProfile,
          arguments: arguments,
          child: const HomeownerEditProfilePage(),
        );
      case homeOwnerMyProfile:
        return _protectedHomeownerRoute(
          routeName: homeOwnerMyProfile,
          arguments: arguments,
          child: const HomeownerMyProfilePage(),
        );
      case homeOwnerSubscriptionPlans:
        return _protectedHomeownerRoute(
          routeName: homeOwnerSubscriptionPlans,
          arguments: arguments,
          child: const HomeownerSubscriptionPlansPage(),
        );
      case homeOwnerHelp:
        return const HomeOwnerHelpPage();
      case homeOwnerAiChat:
        return const HomeOwnerAiChatPage();
      case homeOwnerLiveChat:
        return _protectedHomeownerRoute(
          routeName: homeOwnerLiveChat,
          arguments: arguments,
          message:
              'Enter your phone number to chat with support from your account.',
          child: const HomeOwnerLiveChatPage(),
        );
      case homeOwnerChatThreads:
        return _protectedHomeownerRoute(
          routeName: homeOwnerChatThreads,
          arguments: arguments,
          message:
              'Enter your phone number to open your homeowner message threads.',
          child: const HomeOwnerChatThreadsPage(),
        );
      case homeOwnerArchitectChat:
        return _protectedHomeownerRoute(
          routeName: homeOwnerArchitectChat,
          arguments: arguments,
          message:
              'Enter your phone number to open this architect conversation.',
          child: const HomeownerArchitectChatPage(),
        );
      case homeOwnerProjectBids:
        return _protectedHomeownerRoute(
          routeName: homeOwnerProjectBids,
          arguments: arguments,
          message:
              'Enter your phone number to review bids and respond to vendors.',
          child: const HomeOwnerProjectBidsPage(),
        );
      case homeOwnerBidVendorChat:
        return _protectedHomeownerRoute(
          routeName: homeOwnerBidVendorChat,
          arguments: arguments,
          message:
              'Enter your phone number to chat with a vendor about your bid.',
          child: const HomeOwnerBidVendorChatPage(),
        );
      case homeOwnerFabricatorProfile:
      case _legacyHomeOwnerFabricatorProfile:
        return _protectedHomeownerRoute(
          routeName: routeName,
          arguments: arguments,
          child: const FabricatorProfilePage(),
        );
      case homeOwnerArchitectProfile:
        return _protectedHomeownerRoute(
          routeName: homeOwnerArchitectProfile,
          arguments: arguments,
          message: 'Enter your phone number to contact this architect.',
          child: const HomeownerArchitectProfilePage(),
        );
      case homeOwnerDesigners:
        return const HomeownerDesignersPage();
      case homeOwnerArchitectInquiry:
        return _protectedHomeownerRoute(
          routeName: homeOwnerArchitectInquiry,
          arguments: arguments,
          message: 'Enter your phone number to contact this architect.',
          child: const HomeownerArchitectInquiryPage(),
        );
      case homeOwnerPortfolioPdfViewer:
        return _protectedHomeownerRoute(
          routeName: homeOwnerPortfolioPdfViewer,
          arguments: arguments,
          message: 'Enter your phone number to view this portfolio document.',
          child: const HomeownerPortfolioPdfViewerPage(),
        );
      case homeOwnerVerifiedFabricators:
        return const HomeownerVerifiedFabricatorsPage();
      case homeOwnerFabricatorPastProjectDetails:
        return _protectedHomeownerRoute(
          routeName: homeOwnerFabricatorPastProjectDetails,
          arguments: arguments,
          child: const FabricatorPastProjectDetailsPage(),
        );
      case homeOwnerFabricatorPublicChat:
        return _protectedHomeownerRoute(
          routeName: homeOwnerFabricatorPublicChat,
          arguments: arguments,
          child: const HomeownerPublicFabricatorChatPage(),
        );
      case homeOwnerCheckout:
        return _protectedHomeownerRoute(
          routeName: homeOwnerCheckout,
          arguments: arguments,
          message: 'Enter your phone number to continue to checkout.',
          child: const HomeOwnerCheckoutPage(),
        );
      case homeOwnerCheckoutPaymentProof:
        final proofArgs = RouteArgs.fromObject(arguments);
        return _protectedHomeownerRoute(
          routeName: homeOwnerCheckoutPaymentProof,
          arguments: arguments,
          message: 'Enter your phone number to continue payment verification.',
          child: HomeOwnerCheckoutPaymentProofPage.fromRouteArgs(proofArgs),
        );
      case fabricatorInterface:
        return const FabricatorInterfacePage();
      case fabricatorMainGate:
        return const HomeOwnerInspirationGalleryPage();
      case fabricatorWindowsEstimate:
        return const HomeOwnerWindowEstimatePage();
      case fabricatorSafetyGrills:
        return const HomeOwnerSafetyGrillsPage();
      case fabricatorWardrobePanels:
        return const HomeOwnerWardrobePanelsPage();
      default:
        return const SplashPage();
    }
  }
}

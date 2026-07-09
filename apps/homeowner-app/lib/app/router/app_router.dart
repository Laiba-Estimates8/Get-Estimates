import 'package:app/app/debug/test_watermark_screen.dart';
import 'package:app/app/app_navigator.dart';
import 'package:app/app/startup/splash_page.dart';
import 'package:app/features/onboarding/presentation/pages/onboarding_page_two.dart';
import 'package:app/features/onboarding/presentation/pages/onboarding_page_three.dart';
import 'package:app/features/auth/presentation/pages/login_signup_page_one.dart';
import 'package:app/features/auth/presentation/pages/login_signup_page_three_sign_up_form.dart';
import 'package:app/features/auth/presentation/pages/login_signup_page_four_phone_number.dart';
import 'package:app/features/auth/presentation/pages/login_signup_page_five_otp_verification.dart';
import 'package:app/features/auth/presentation/pages/login_signup_page_six_sign_in.dart';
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
import 'package:app/features/shell/presentation/pages/home_owner_home_browse_placeholder_page.dart';
import 'package:app/features/inspiration_gallery/presentation/pages/home_owner_inspiration_gallery_page.dart';
import 'package:app/features/inspiration_gallery/presentation/pages/home_owner_inspiration_product_details_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/homeowner_visualize_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/homeowner_window_estimate_details_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/homeowner_window_estimate_type_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/homeowner_window_estimate_summary_page.dart';
import 'package:app/features/estimates/preview/presentation/pages/homeowner_estimate_preview_page.dart';
import 'package:app/features/notifications/presentation/pages/homeowner_notification_page.dart';
import 'package:app/app/router/homeowner_shell_route_names.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_main_shell.dart';
import 'package:app/features/profile/presentation/pages/homeowner_edit_profile_page.dart';
import 'package:app/features/help/presentation/pages/home_owner_help_page.dart';
import 'package:app/features/ai_chat/presentation/pages/home_owner_ai_chat_page.dart';
import 'package:app/features/messaging/presentation/pages/homeowner_live_chat_page.dart';
import 'package:app/features/messaging/presentation/pages/homeowner_chat_threads_page.dart';
import 'package:app/features/checkout/presentation/pages/homeowner_checkout_page.dart';
import 'package:app/features/checkout/presentation/pages/homeowner_checkout_payment_proof_page.dart';
import 'package:app/features/bid_projects/presentation/pages/homeowner_project_bids_page.dart';
import 'package:app/features/bid_projects/presentation/pages/homeowner_bid_vendor_chat_page.dart';
import 'package:app/features/profile/presentation/pages/homeowner_fabricator_profile_page.dart';
import 'package:app/features/shell/presentation/widgets/homeowner_protected_route_gate.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/app/router/home_owner_saved_tab.dart';
import 'package:app/core/logging/route_logging.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  static const splash = '/';
  static const testWatermark = '/debug/test-watermark';
  static const onboardingTwo = '/onboarding-2';
  static const onboardingThree = '/onboarding-3';
  static const loginSignupOne = '/login-signup-1';
  static const loginSignupThreeSignUpForm = '/login-signup-3-sign-up-form';
  static const loginSignupFourPhoneNumber = '/login-signup-4-phone-number';
  static const loginSignupFiveOtpVerification =
      '/login-signup-5-otp-verification';
  static const loginSignupSixSignIn = '/login-signup-6-sign-in';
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
  static const homeOwnerHomeBrowsePlaceholder =
      '/role/home-owner/browse-placeholder';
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

  static const homeOwnerEditProfile = '/role/home-owner/profile/edit';
  static const homeOwnerHelp = '/role/home-owner/help';
  static const homeOwnerAiChat = '/role/home-owner/help/ai-chat';
  static const homeOwnerLiveChat = '/role/home-owner/help/live-chat';
  static const homeOwnerChatThreads = '/role/home-owner/messages';
  static const homeOwnerProjectBids = '/role/home-owner/projects/bids';
  static const homeOwnerBidVendorChat =
      '/role/home-owner/projects/bids/vendor-chat';
  static const homeOwnerFabricatorProfile =
      '/role/home-owner/projects/bids/fabricator-profile';
  static const homeOwnerCheckout = '/role/home-owner/checkout';
  static const homeOwnerCheckoutPaymentProof =
      '/role/home-owner/checkout/payment-proof';
  static const fabricatorInterface = '/role/fabricator';
  static const fabricatorMainGate = '/role/fabricator/main-gate';
  static const fabricatorWindowsEstimate = '/role/fabricator/windows-estimate';
  static const fabricatorSafetyGrills = '/role/fabricator/safety-grills';
  static const fabricatorWardrobePanels = '/role/fabricator/wardrobe-panels';

  /// No transition: next route is shown on the first frame (instant).
  static const _transitionDuration = Duration.zero;
  static final HomeownerRouteLoggingCoordinator _routeLogging =
      HomeownerRouteLoggingCoordinator.instance;
  static final NavigatorObserver _routeLoggingObserver = _routeLogging
      .buildObserver();
  static final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<NavigatorState> _legacyNavigatorKey = AppNavigator.key;

  static List<NavigatorObserver> get navigatorObservers => <NavigatorObserver>[
    _routeLoggingObserver,
  ];

  static void go(BuildContext context, String routeName, {Object? arguments}) {
    GoRouter.of(context).go(routeName, extra: arguments);
  }

  static Future<T?> push<T extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) {
    return GoRouter.of(context).push<T>(routeName, extra: arguments);
  }

  static GoRouter buildRouter({String initialLocation = splash}) {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: _normalizeLocation(initialLocation),
      routes: <RouteBase>[
        GoRoute(
          path: splash,
          name: splash,
          pageBuilder: (context, state) {
            return NoTransitionPage<void>(
              key: state.pageKey,
              name: splash,
              child: _HomeownerLegacyNavigatorHost(
                routeName: _legacyRouteNameFromUri(state.uri),
                routeArguments: state.extra,
              ),
            );
          },
        ),
        GoRoute(
          path: '/:legacyPath(.*)',
          name: 'homeowner-legacy-route',
          pageBuilder: (context, state) {
            return NoTransitionPage<void>(
              key: state.pageKey,
              name: state.uri.path,
              child: _HomeownerLegacyNavigatorHost(
                routeName: _legacyRouteNameFromUri(state.uri),
                routeArguments: state.extra,
              ),
            );
          },
        ),
      ],
    );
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

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    logOnGenerateRouteStart(settings.name);
    switch (settings.name) {
      case splash:
        return _buildRoute(child: const SplashPage(), settings: settings);
      case testWatermark:
        if (!kDebugMode) {
          return _buildRoute(child: const SplashPage(), settings: settings);
        }
        return _buildRoute(
          child: const TestWatermarkScreen(),
          settings: settings,
        );
      case onboardingTwo:
        return _buildRoute(
          child: const OnboardingPageTwo(),
          settings: settings,
        );
      case onboardingThree:
        return _buildRoute(
          child: const OnboardingPageThree(),
          settings: settings,
        );
      case loginSignupOne:
        return _buildRoute(
          child: const LoginSignupPageOne(),
          settings: settings,
        );
      case loginSignupThreeSignUpForm:
        return _buildRoute(
          child: const LoginSignupPageThreeSignUpForm(),
          settings: settings,
        );
      case loginSignupFourPhoneNumber:
        return _buildRoute(
          child: const LoginSignupPageFourPhoneNumber(),
          settings: settings,
        );
      case loginSignupFiveOtpVerification:
        return _buildRoute(
          child: const LoginSignupPageFiveOtpVerification(),
          settings: settings,
        );
      case loginSignupSixSignIn:
        return _buildRoute(
          child: const LoginSignupPageSixSignIn(),
          settings: settings,
        );
      case homeOwnerInterface:
        return _buildRoute(
          child: const HomeOwnerMainShell(initialTabIndex: 0),
          settings: settings,
        );
      case homeOwnerLetsCalculate:
        return _buildRoute(
          child: const HomeOwnerLetsCalculatePage(),
          settings: settings,
        );
      case homeOwnerLetsCalculateDoorsGate:
        return _buildRoute(
          child: const HomeOwnerLetsCalculateDoorsGatePage(),
          settings: settings,
        );
      case homeOwnerWardrobePanels:
        return _buildRoute(
          child: const HomeOwnerWardrobePanelsPage(),
          settings: settings,
        );
      case homeOwnerAluminumPanels:
        return _buildRoute(
          child: const HomeOwnerAluminumPanelsPage(),
          settings: settings,
        );
      case homeOwnerAluminumPanelsDetails:
        return _buildRoute(
          child: const HomeOwnerAluminumPanelsDetailsPage(),
          settings: settings,
        );
      case homeOwnerAluminumPanelsDesign:
        return _buildRoute(
          child: const HomeOwnerAluminumPanelsDesignPage(),
          settings: settings,
        );
      case homeOwnerAluminumPanelsSummary:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: HomeOwnerAluminumPanelsSummaryPage(
            designId:
                RouteArgs.string(args, 'designId') ?? 'aluminum-panel-design',
            title: RouteArgs.string(args, 'title') ?? 'Aluminum Panel Design',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            previewImageUrl: RouteArgs.string(args, 'previewImageUrl'),
            previewImageAssets: RouteArgs.stringList(
              args,
              'previewImageAssets',
            ),
            flowLabel: RouteArgs.string(args, 'flowLabel') ?? 'Aluminum Panels',
            lengthText: RouteArgs.string(args, 'length') ?? '0',
            heightText: RouteArgs.string(args, 'height') ?? '0',
            viewingSavedEstimate:
                RouteArgs.boolValue(args, 'viewingSavedEstimate') ?? false,
            savedEstimateFirestoreDocId: RouteArgs.string(
              args,
              'savedEstimateFirestoreDocId',
            ),
          ),
          settings: settings,
        );
      case homeOwnerSpaceDesigner:
        return _buildRoute(
          child: const HomeOwnerSpaceDesignerPage(),
          settings: settings,
        );
      case homeOwnerExteriorPlotSizes:
        return _buildRoute(
          child: const HomeOwnerExteriorPlotSizesPage(),
          settings: settings,
        );
      case homeOwnerCeilings:
        return _buildRoute(
          child: const HomeOwnerCeilingsPage(),
          settings: settings,
        );
      case homeOwnerSafetyGrills:
        return _buildRoute(
          child: const HomeOwnerSafetyGrillsPage(),
          settings: settings,
        );
      case homeOwnerSafetyGrillsDimensions:
        return _buildRoute(
          child: const HomeOwnerSafetyGrillsDimensionsPage(),
          settings: settings,
        );
      case homeOwnerCeilingsDimensions:
        return _buildRoute(
          child: const HomeOwnerCeilingsDimensionsPage(),
          settings: settings,
        );
      case homeOwnerSafetyGrillsEstimate:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: HomeOwnerSafetyGrillsEstimatePage(
            estimateName:
                RouteArgs.string(args, 'estimateName') ?? 'Railings & Grills',
            lengthText: RouteArgs.string(args, 'length') ?? '0',
            heightText: RouteArgs.string(args, 'height') ?? '0',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            previewImageAssets: RouteArgs.stringList(
              args,
              'previewImageAssets',
            ),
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
          ),
          settings: settings,
        );
      case homeOwnerMainGateEstimate:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: HomeOwnerMainGateEstimatePage(
            estimateName: RouteArgs.string(args, 'estimateName') ?? 'Main Gate',
            lengthText: RouteArgs.string(args, 'length') ?? '0',
            heightText: RouteArgs.string(args, 'height') ?? '0',
            pillarOption:
                RouteArgs.string(args, 'pillarOption') ?? 'Without MS Pillar',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            previewImageAssets: RouteArgs.stringList(
              args,
              'previewImageAssets',
            ),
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
          ),
          settings: settings,
        );
      case homeOwnerCeilingsEstimate:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: HomeOwnerCeilingsEstimatePage(
            estimateName: RouteArgs.string(args, 'estimateName') ?? 'Ceilings',
            lengthText: RouteArgs.string(args, 'length') ?? '0',
            heightText: RouteArgs.string(args, 'height') ?? '0',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            previewImageAssets: RouteArgs.stringList(
              args,
              'previewImageAssets',
            ),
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
          ),
          settings: settings,
        );
      case homeOwnerInspirationGallery:
        return _buildRoute(
          child: const HomeOwnerInspirationGalleryPage(),
          settings: settings,
        );
      case homeOwnerInspirationProductDetails:
        return _buildRoute(
          child: HomeOwnerInspirationProductDetailsPage(
            routeArguments: RouteArgs.fromObject(settings.arguments),
          ),
          settings: settings,
        );
      case homeOwnerHomeBrowsePlaceholder:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: HomeOwnerHomeBrowsePlaceholderPage(
            title: RouteArgs.string(args, 'title') ?? 'Browse',
          ),
          settings: settings,
        );
      case homeOwnerWindowEstimate:
        return _buildRoute(
          child: const HomeOwnerWindowEstimatePage(),
          settings: settings,
        );
      case homeOwnerWindowEstimateDetails:
        return _buildRoute(
          child: const HomeOwnerWindowEstimateDetailsPage(),
          settings: settings,
        );
      case homeOwnerWindowEstimateType:
        return _buildRoute(
          child: const HomeOwnerWindowEstimateTypePage(),
          settings: settings,
        );
      case homeOwnerWindowEstimateSummary:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: HomeOwnerWindowEstimateSummaryPage(
            designId: RouteArgs.string(args, 'designId') ?? 'window-design',
            title: RouteArgs.string(args, 'title') ?? 'Window Design',
            windowEstimates: RouteArgs.list(args, 'windowEstimates'),
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            previewImageAssets: RouteArgs.stringList(
              args,
              'previewImageAssets',
            ),
            materialType: RouteArgs.string(args, 'materialType') ?? 'UPVC',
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
          ),
          settings: settings,
        );
      case homeOwnerEstimatePreview:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: HomeOwnerEstimatePreviewPage(
            designId: RouteArgs.string(args, 'designId') ?? 'window-design',
            title: RouteArgs.string(args, 'title') ?? 'Window Estimate',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            previewImageAssets: RouteArgs.stringList(
              args,
              'previewImageAssets',
            ),
            dateText: RouteArgs.string(args, 'dateText'),
          ),
          settings: settings,
        );
      case homeOwnerNotification:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerNotification,
            arguments: settings.arguments,
            message:
                'Enter your phone number to view your homeowner notifications.',
            child: const HomeownerNotificationPage(),
          ),
          settings: settings,
        );
      case homeOwnerEstimates:
        final estArgs = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerEstimates,
            arguments: settings.arguments,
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
          ),
          settings: settings,
        );
      case homeOwnerProjects:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerProjects,
            arguments: settings.arguments,
            message:
                'Enter your phone number to manage your homeowner projects.',
            child: const HomeOwnerMainShell(initialTabIndex: 2),
          ),
          settings: settings,
        );
      case homeOwnerProfile:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerProfile,
            arguments: settings.arguments,
            message:
                'Enter your phone number to open profile, settings, and account tools.',
            child: const HomeOwnerMainShell(initialTabIndex: 3),
          ),
          settings: settings,
        );
      case homeOwnerEditProfile:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerEditProfile,
            arguments: settings.arguments,
            child: const HomeownerEditProfilePage(),
          ),
          settings: settings,
        );
      case homeOwnerHelp:
        return _buildRoute(
          child: const HomeOwnerHelpPage(),
          settings: settings,
        );
      case homeOwnerAiChat:
        return _buildRoute(
          child: const HomeOwnerAiChatPage(),
          settings: settings,
        );
      case homeOwnerLiveChat:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerLiveChat,
            arguments: settings.arguments,
            message:
                'Enter your phone number to chat with support from your account.',
            child: const HomeOwnerLiveChatPage(),
          ),
          settings: settings,
        );
      case homeOwnerChatThreads:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerChatThreads,
            arguments: settings.arguments,
            message:
                'Enter your phone number to open your homeowner message threads.',
            child: const HomeOwnerChatThreadsPage(),
          ),
          settings: settings,
        );
      case homeOwnerProjectBids:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerProjectBids,
            arguments: settings.arguments,
            message:
                'Enter your phone number to review bids and respond to vendors.',
            child: const HomeOwnerProjectBidsPage(),
          ),
          settings: settings,
        );
      case homeOwnerBidVendorChat:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerBidVendorChat,
            arguments: settings.arguments,
            message:
                'Enter your phone number to chat with a vendor about your bid.',
            child: const HomeOwnerBidVendorChatPage(),
          ),
          settings: settings,
        );
      case homeOwnerFabricatorProfile:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerFabricatorProfile,
            arguments: settings.arguments,
            child: const HomeOwnerFabricatorProfilePage(),
          ),
          settings: settings,
        );
      case homeOwnerCheckout:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerCheckout,
            arguments: settings.arguments,
            message: 'Enter your phone number to continue to checkout.',
            child: const HomeOwnerCheckoutPage(),
          ),
          settings: settings,
        );
      case homeOwnerCheckoutPaymentProof:
        final proofArgs = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerCheckoutPaymentProof,
            arguments: settings.arguments,
            message:
                'Enter your phone number to continue payment verification.',
            child: HomeOwnerCheckoutPaymentProofPage.fromRouteArgs(proofArgs),
          ),
          settings: settings,
        );
      case fabricatorInterface:
        return _buildRoute(
          child: const FabricatorInterfacePage(),
          settings: settings,
        );
      case fabricatorMainGate:
        return _buildRoute(
          child: const HomeOwnerInspirationGalleryPage(),
          settings: RouteSettings(
            name: settings.name,
            arguments: const <String, dynamic>{
              'flowKind': 'mainGate',
              'flowLabel': 'Main Gate',
              'materialType': 'UPVC',
            },
          ),
        );
      case fabricatorWindowsEstimate:
        return _buildRoute(
          child: const HomeOwnerWindowEstimatePage(),
          settings: settings,
        );
      case fabricatorSafetyGrills:
        return _buildRoute(
          child: const HomeOwnerSafetyGrillsPage(),
          settings: RouteSettings(
            name: settings.name,
            arguments: const {
              'flowKind': 'safetyGrills',
              'flowLabel': 'Railings & Grills',
              'materialType': 'UPVC',
            },
          ),
        );
      case fabricatorWardrobePanels:
        return _buildRoute(
          child: const HomeOwnerWardrobePanelsPage(),
          settings: settings,
        );
      default:
        return _buildRoute(child: const SplashPage(), settings: settings);
    }
  }
}

class _HomeownerLegacyNavigatorHost extends StatefulWidget {
  const _HomeownerLegacyNavigatorHost({
    required this.routeName,
    this.routeArguments,
  });

  final String routeName;
  final Object? routeArguments;

  @override
  State<_HomeownerLegacyNavigatorHost> createState() =>
      _HomeownerLegacyNavigatorHostState();
}

class _HomeownerLegacyNavigatorHostState
    extends State<_HomeownerLegacyNavigatorHost> {
  String? _lastSyncedRouteName;
  Object? _lastSyncedRouteArguments;

  @override
  void initState() {
    super.initState();
    _lastSyncedRouteName = widget.routeName;
    _lastSyncedRouteArguments = widget.routeArguments;
  }

  @override
  void didUpdateWidget(covariant _HomeownerLegacyNavigatorHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.routeName == widget.routeName &&
        identical(oldWidget.routeArguments, widget.routeArguments)) {
      return;
    }
    _syncLegacyRoute();
  }

  void _syncLegacyRoute() {
    final targetRouteName = widget.routeName;
    final targetRouteArguments = widget.routeArguments;
    if (_lastSyncedRouteName == targetRouteName &&
        identical(_lastSyncedRouteArguments, targetRouteArguments)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = AppRouter._legacyNavigatorKey.currentState;
      if (!mounted || navigator == null) {
        return;
      }
      _lastSyncedRouteName = targetRouteName;
      _lastSyncedRouteArguments = targetRouteArguments;
      navigator.pushNamedAndRemoveUntil(
        targetRouteName,
        (route) => false,
        arguments: targetRouteArguments,
      );
    });
  }

  List<Route<dynamic>> _buildInitialRoutes() {
    return <Route<dynamic>>[
      AppRouter.onGenerateRoute(
        RouteSettings(name: widget.routeName, arguments: widget.routeArguments),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: AppRouter._legacyNavigatorKey,
      observers: AppRouter.navigatorObservers,
      onGenerateInitialRoutes: (navigator, initialRouteName) =>
          _buildInitialRoutes(),
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}

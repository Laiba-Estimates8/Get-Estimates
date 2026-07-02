import 'package:app/presentation/pages/onboarding/splash_page.dart';
import 'package:app/screens/test_watermark_screen.dart';
import 'package:app/presentation/pages/onboarding/onboarding_page_two.dart';
import 'package:app/presentation/pages/onboarding/onboarding_page_three.dart';
import 'package:app/presentation/pages/auth/login_signup_page_one.dart';
import 'package:app/presentation/pages/auth/login_signup_page_three_sign_up_form.dart';
import 'package:app/presentation/pages/auth/login_signup_page_four_phone_number.dart';
import 'package:app/presentation/pages/auth/login_signup_page_five_otp_verification.dart';
import 'package:app/presentation/pages/auth/login_signup_page_six_sign_in.dart';
import 'package:app/presentation/pages/roles/fabricator_interface_page.dart';
import 'package:app/presentation/pages/roles/home_owner_lets_calculate_page.dart';
import 'package:app/presentation/pages/roles/home_owner_lets_calculate_doors_gate_page.dart';
import 'package:app/presentation/pages/roles/home_owner_wardrobe_panels_page.dart';
import 'package:app/presentation/pages/roles/home_owner_aluminum_panels_page.dart';
import 'package:app/presentation/pages/roles/home_owner_aluminum_panels_details_page.dart';
import 'package:app/presentation/pages/roles/home_owner_aluminum_panels_design_page.dart';
import 'package:app/presentation/pages/roles/home_owner_aluminum_panels_summary_page.dart';
import 'package:app/presentation/pages/roles/home_owner_space_designer_page.dart';
import 'package:app/presentation/pages/roles/home_owner_exterior_plot_sizes_page.dart';
import 'package:app/presentation/pages/roles/home_owner_ceilings_page.dart';
import 'package:app/presentation/pages/roles/home_owner_ceilings_dimensions_page.dart';
import 'package:app/presentation/pages/roles/home_owner_safety_grills_dimensions_page.dart';
import 'package:app/presentation/pages/roles/home_owner_safety_grills_page.dart';
import 'package:app/presentation/pages/roles/home_owner_safety_grills_estimate_page.dart';
import 'package:app/presentation/pages/roles/home_owner_main_gate_estimate_page.dart';
import 'package:app/presentation/pages/roles/home_owner_ceilings_estimate_page.dart';
import 'package:app/presentation/pages/roles/home_owner_home_browse_placeholder_page.dart';
import 'package:app/presentation/pages/roles/home_owner_inspiration_gallery_page.dart';
import 'package:app/presentation/pages/roles/home_owner_inspiration_product_details_page.dart';
import 'package:app/presentation/pages/roles/home_owner_visualize_page.dart';
import 'package:app/presentation/pages/roles/home_owner_window_estimate_details_page.dart';
import 'package:app/presentation/pages/roles/home_owner_window_estimate_type_page.dart';
import 'package:app/presentation/pages/roles/home_owner_window_estimate_summary_page.dart';
import 'package:app/presentation/pages/roles/home_owner_window_mesh_measure_page.dart';
import 'package:app/presentation/pages/roles/home_owner_ar_window_measure_page.dart';
import 'package:app/presentation/pages/roles/home_owner_ar_window_place_page.dart';
import 'package:app/presentation/pages/roles/home_owner_window_glb_viewer_page.dart';
import 'package:app/presentation/pages/roles/home_owner_estimate_preview_page.dart';
import 'package:app/presentation/pages/roles/home_owner_notification_page.dart';
import 'package:app/presentation/widgets/home_owner_main_shell.dart';
import 'package:app/presentation/pages/roles/home_owner_edit_profile_page.dart';
import 'package:app/presentation/pages/roles/home_owner_help_page.dart';
import 'package:app/presentation/pages/roles/home_owner_ai_chat_page.dart';
import 'package:app/presentation/pages/roles/home_owner_live_chat_page.dart';
import 'package:app/presentation/pages/roles/home_owner_chat_threads_page.dart';
import 'package:app/presentation/pages/roles/home_owner_checkout_page.dart';
import 'package:app/presentation/pages/roles/home_owner_checkout_payment_proof_page.dart';
import 'package:app/presentation/pages/roles/home_owner_project_bids_page.dart';
import 'package:app/presentation/pages/roles/home_owner_bid_vendor_chat_page.dart';
import 'package:app/presentation/pages/roles/home_owner_fabricator_profile_page.dart';
import 'package:app/presentation/widgets/homeowner_protected_route_gate.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/home_owner/home_owner_notification_navigation.dart';
import 'package:app/core/home_owner/home_owner_saved_tab.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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
  static const homeOwnerInterface = '/role/home-owner';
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
  static const homeOwnerWindowMeshMeasure =
      '/role/home-owner/window-mesh-measure';
  static const homeOwnerArWindowMeasure =
      '/role/home-owner/window-mesh-measure-ar';
  static const homeOwnerWindowGlbViewer = '/role/home-owner/window-glb-viewer';
  static const homeOwnerArWindowPlace = '/role/home-owner/window-ar-place';
  static const homeOwnerEstimatePreview = '/role/home-owner/estimates/preview';
  static const homeOwnerNotification = '/role/home-owner/notification';
  static const homeOwnerEstimates = '/role/home-owner/estimates';
  static const homeOwnerProjects = '/role/home-owner/projects';
  static const homeOwnerProfile = '/role/home-owner/profile';

  /// Arguments key when opening profile via [pushReplacementNamed] so back restores the prior tab.
  static const String homeOwnerProfilePopRouteKey = 'profilePopRoute';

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

  static PageRouteBuilder<T> _buildRoute<T>({
    required Widget child,
    required RouteSettings settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      opaque: true,
      transitionDuration: _transitionDuration,
      reverseTransitionDuration: _transitionDuration,
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          child,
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
    String message =
        'Create an account or log in with OTP to open this part of the app.',
  }) {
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
      case homeOwnerWindowMeshMeasure:
        return _buildRoute(
          child: const HomeOwnerWindowMeshMeasurePage(),
          settings: settings,
        );
      case homeOwnerArWindowMeasure:
        return _buildRoute(
          child: const HomeOwnerArWindowMeasurePage(),
          settings: settings,
        );
      case homeOwnerWindowGlbViewer:
        return _buildRoute(
          child: const HomeOwnerWindowGlbViewerPage(),
          settings: settings,
        );
      case homeOwnerArWindowPlace:
        return _buildRoute(
          child: const HomeOwnerArWindowPlacePage(),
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
                'Sign up or log in with OTP to view your homeowner notifications.',
            child: const HomeOwnerNotificationPage(),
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
                'Sign up or log in with OTP to open your saved estimates and synced items.',
            child: HomeOwnerMainShell(
              initialTabIndex: 1,
              highlightEstimateId: RouteArgs.string(
                estArgs,
                kHomeOwnerEstimateHighlightIdArg,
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
                'Sign up or log in with OTP to manage your homeowner projects.',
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
                'Sign up or log in with OTP to open profile, settings, and account tools.',
            child: const HomeOwnerMainShell(initialTabIndex: 3),
          ),
          settings: settings,
        );
      case homeOwnerEditProfile:
        return _buildRoute(
          child: _protectedHomeownerRoute(
            routeName: homeOwnerEditProfile,
            arguments: settings.arguments,
            child: const HomeOwnerEditProfilePage(),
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
                'Sign up or log in with OTP to chat with support from your account.',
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
                'Sign up or log in with OTP to open your homeowner message threads.',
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
                'Sign up or log in with OTP to review bids and respond to vendors.',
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
                'Sign up or log in with OTP to chat with a vendor about your bid.',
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
            message: 'Sign up or log in with OTP to continue to checkout.',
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
                'Sign up or log in with OTP to continue payment verification.',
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

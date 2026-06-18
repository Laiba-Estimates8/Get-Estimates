import 'package:app/presentation/pages/onboarding/splash_page.dart';
import 'package:app/presentation/pages/onboarding/onboarding_page_two.dart';
import 'package:app/presentation/pages/auth/login_signup_page_one.dart';
import 'package:app/presentation/pages/auth/login_signup_page_three_sign_up_form.dart';
import 'package:app/presentation/pages/auth/login_signup_page_four_phone_number.dart';
import 'package:app/presentation/pages/auth/login_signup_page_five_otp_verification.dart';
import 'package:app/presentation/pages/auth/login_signup_page_six_sign_in.dart';
import 'package:app/presentation/pages/auth/reset_password_page.dart';
import 'package:app/presentation/pages/auth/change_password_page.dart';
import 'package:app/presentation/pages/auth/fabricator_verification_page.dart';
import 'package:app/presentation/pages/auth/fabricator_approval_pending_page.dart';
import 'package:app/presentation/pages/roles/fabricator_interface_page.dart';
import 'package:app/presentation/pages/roles/fabricator_lets_calculate_page.dart';
import 'package:app/presentation/pages/roles/fabricator_lets_calculate_doors_gate_page.dart';
import 'package:app/presentation/pages/roles/fabricator_wardrobe_panels_page.dart';
import 'package:app/presentation/pages/roles/fabricator_aluminum_panels_page.dart';
import 'package:app/presentation/pages/roles/fabricator_aluminum_panels_details_page.dart';
import 'package:app/presentation/pages/roles/fabricator_aluminum_panels_design_page.dart';
import 'package:app/presentation/pages/roles/fabricator_aluminum_panels_summary_page.dart';
import 'package:app/presentation/pages/roles/fabricator_space_designer_page.dart';
import 'package:app/presentation/pages/roles/fabricator_safety_grills_page.dart';
import 'package:app/presentation/pages/roles/fabricator_safety_grills_style_page.dart';
import 'package:app/presentation/pages/roles/fabricator_safety_grills_dimensions_page.dart';
import 'package:app/presentation/pages/roles/fabricator_safety_grills_estimate_page.dart';
import 'package:app/presentation/pages/roles/fabricator_main_gate_estimate_page.dart';
import 'package:app/presentation/pages/roles/fabricator_inspiration_gallery_page.dart';
import 'package:app/presentation/pages/roles/fabricator_inspiration_product_details_page.dart';
import 'package:app/presentation/pages/roles/fabricator_visualize_page.dart';
import 'package:app/presentation/pages/roles/fabricator_window_estimate_details_page.dart';
import 'package:app/presentation/pages/roles/fabricator_window_estimate_type_page.dart';
import 'package:app/presentation/pages/roles/fabricator_window_estimate_summary_page.dart';
import 'package:app/presentation/pages/roles/fabricator_estimate_preview_page.dart';
import 'package:app/presentation/pages/roles/fabricator_notification_page.dart';
import 'package:app/presentation/pages/roles/fabricator_estimates_page.dart';
import 'package:app/presentation/pages/roles/fabricator_projects_page.dart';
import 'package:app/presentation/pages/roles/fabricator_profile_page.dart';
import 'package:app/presentation/pages/roles/fabricator_edit_profile_page.dart';
import 'package:app/presentation/pages/roles/fabricator_help_page.dart';
import 'package:app/presentation/pages/roles/fabricator_live_chat_page.dart';
import 'package:app/presentation/pages/roles/fabricator_bid_chat_page.dart';
import 'package:app/presentation/pages/roles/fabricator_project_bids_page.dart';
import 'package:app/presentation/pages/roles/fabricator_submit_bid_page.dart';
import 'package:app/presentation/pages/roles/fabricator_messages_page.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AppRouter {
  static const splash = '/';
  static const onboardingTwo = '/onboarding-2';
  static const loginSignupOne = '/login-signup-1';
  static const loginSignupThreeSignUpForm = '/login-signup-3-sign-up-form';
  static const loginSignupFourPhoneNumber = '/login-signup-4-phone-number';
  static const loginSignupFiveOtpVerification =
      '/login-signup-5-otp-verification';
  static const loginSignupSixSignIn = '/login-signup-6-sign-in';
  static const resetPassword = '/reset-password';
  static const changePassword = '/change-password';
  static const fabricatorVerification = '/fabricator-verification';
  static const fabricatorApprovalPending = '/fabricator-approval-pending';
  static const fabricatorInterface = '/role/fabricator';
  static const fabricatorLetsCalculate = '/role/fabricator/page-2';
  static const fabricatorLetsCalculateDoorsGate =
      '/role/fabricator/page-2-doors-gate';
  static const fabricatorWardrobePanels =
      '/role/fabricator/page-2-wardrobe-panels';
  static const fabricatorAluminumPanels =
      '/role/fabricator/page-2-aluminum-panels';
  static const fabricatorAluminumPanelsDetails =
      '/role/fabricator/page-2-aluminum-panels-details';
  static const fabricatorAluminumPanelsDesign =
      '/role/fabricator/page-2-aluminum-panels-design';
  static const fabricatorAluminumPanelsSummary =
      '/role/fabricator/page-2-aluminum-panels-summary';
  static const fabricatorSpaceDesigner =
      '/role/fabricator/page-2-space-designer';
  static const fabricatorSafetyGrills = '/role/fabricator/page-2-safety-grills';
  static const fabricatorSafetyGrillsStyle =
      '/role/fabricator/page-2-safety-grills-style';
  static const fabricatorSafetyGrillsDimensions =
      '/role/fabricator/page-2-safety-grills-dimensions';
  static const fabricatorSafetyGrillsEstimate =
      '/role/fabricator/page-2-safety-grills-estimate';
  static const fabricatorMainGateEstimate =
      '/role/fabricator/page-2-main-gate-estimate';
  static const fabricatorInspirationGallery =
      '/role/fabricator/page-2-inspiration-gallery';
  static const fabricatorInspirationProductDetails =
      '/role/fabricator/page-2-inspiration-product-details';
  static const fabricatorWindowEstimate =
      '/role/fabricator/page-2-window-estimate';
  static const fabricatorWindowEstimateDetails =
      '/role/fabricator/page-2-window-estimate-details';
  static const fabricatorWindowEstimateType =
      '/role/fabricator/page-2-window-estimate-type';
  static const fabricatorWindowEstimateSummary =
      '/role/fabricator/page-2-window-estimate-summary';
  static const fabricatorEstimatePreview = '/role/fabricator/estimates/preview';
  static const fabricatorNotification = '/role/fabricator/notification';
  static const fabricatorNotifications = '/role/fabricator/notifications';
  static const fabricatorMessages = '/role/fabricator/messages';
  static const fabricatorEstimates = '/role/fabricator/estimates';
  static const fabricatorProjects = '/role/fabricator/projects';
  static const fabricatorProfile = '/role/fabricator/profile';
  static const String fabricatorProfilePopRouteKey = 'profilePopRoute';
  static const String fabricatorProfileUserIdKey = 'profileUserId';
  static const String fabricatorProfileReadOnlyKey = 'profileReadOnly';
  static const String fabricatorPopRouteKey = 'fabricatorPopRoute';
  static const fabricatorEditProfile = '/role/fabricator/profile/edit';
  static const fabricatorHelp = '/role/fabricator/help';
  static const fabricatorLiveChat = '/role/fabricator/help/live-chat';
  static const fabricatorBidChat = '/role/fabricator/projects/bids/chat';
  static const fabricatorProjectBids = '/role/fabricator/projects/bids';
  static const fabricatorSubmitBid = '/role/fabricator/projects/bids/submit';
  static const fabricatorViewSubmittedBid =
      '/role/fabricator/projects/bids/view-submitted';
  static const fabricatorMainGate = '/role/fabricator/main-gate';
  static const fabricatorWindowsEstimate = '/role/fabricator/windows-estimate';
  static const fabricatorSafetyGrillsHub = '/role/fabricator/safety-grills';
  static const fabricatorWardrobePanelsHub = '/role/fabricator/wardrobe-panels';
  static final _fabricatorRouteAliases = <String, String>{
    fabricatorWardrobePanelsHub: fabricatorWardrobePanels,
    fabricatorSafetyGrillsHub: fabricatorSafetyGrills,
    fabricatorNotifications: fabricatorNotification,
  };

  /// Push: new page fades in. Pop: same animation in reverse (fades out).
  static const _transitionDuration = Duration(milliseconds: 280);

  static int _intFromRouteArgs(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  static String _resolveFabricatorRouteName(String? routeName) {
    if (routeName == null) return '';
    return _fabricatorRouteAliases[routeName] ?? routeName;
  }

  static PageRouteBuilder<T> _buildRoute<T>({
    required Widget child,
    required RouteSettings settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      transitionDuration: _transitionDuration,
      reverseTransitionDuration: _transitionDuration,
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(opacity: curved, child: child);
      },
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

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final routeName = _resolveFabricatorRouteName(settings.name);

    switch (routeName) {
      case splash:
        final isSignedInForSplash = FirebaseAuth.instance.currentUser != null;
        return _buildRoute(
          child: isSignedInForSplash
              ? const FabricatorInterfacePage()
              : const SplashPage(),
          settings: settings,
        );
      case onboardingTwo:
        return _buildRoute(
          child: const OnboardingPageTwo(),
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
      case resetPassword:
        return _buildRoute(
          child: const ResetPasswordPage(),
          settings: settings,
        );
      case changePassword:
        return _buildRoute(
          child: const ChangePasswordPage(),
          settings: settings,
        );
      case fabricatorVerification:
        return _buildRoute(
          child: const FabricatorVerificationPage(),
          settings: settings,
        );
      case fabricatorApprovalPending:
        return _buildRoute(
          child: const FabricatorApprovalPendingPage(),
          settings: settings,
        );
      case fabricatorInterface:
        return _buildRoute(
          child: const FabricatorInterfacePage(),
          settings: settings,
        );
      case fabricatorLetsCalculate:
        return _buildRoute(
          child: const FabricatorLetsCalculatePage(),
          settings: settings,
        );
      case fabricatorLetsCalculateDoorsGate:
        return _buildRoute(
          child: const FabricatorLetsCalculateDoorsGatePage(),
          settings: settings,
        );
      case fabricatorWardrobePanels:
        return _buildRoute(
          child: const FabricatorWardrobePanelsPage(),
          settings: settings,
        );
      case fabricatorAluminumPanels:
        return _buildRoute(
          child: const FabricatorAluminumPanelsPage(),
          settings: settings,
        );
      case fabricatorAluminumPanelsDetails:
        return _buildRoute(
          child: const FabricatorAluminumPanelsDetailsPage(),
          settings: settings,
        );
      case fabricatorAluminumPanelsDesign:
        return _buildRoute(
          child: const FabricatorAluminumPanelsDesignPage(),
          settings: settings,
        );
      case fabricatorAluminumPanelsSummary:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: FabricatorAluminumPanelsSummaryPage(
            designId:
                RouteArgs.string(args, 'designId') ?? 'aluminum-panel-design',
            title: RouteArgs.string(args, 'title') ?? 'Aluminum Panel Design',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            flowLabel: RouteArgs.string(args, 'flowLabel') ?? 'Aluminum Panels',
            folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          ),
          settings: settings,
        );
      case fabricatorSpaceDesigner:
        return _buildRoute(
          child: const FabricatorSpaceDesignerPage(),
          settings: settings,
        );
      case fabricatorSafetyGrills:
        return _buildRoute(
          child: const FabricatorSafetyGrillsPage(),
          settings: settings,
        );
      case fabricatorSafetyGrillsStyle:
        return _buildRoute(
          child: const FabricatorSafetyGrillsStylePage(),
          settings: settings,
        );
      case fabricatorSafetyGrillsDimensions:
        return _buildRoute(
          child: const FabricatorSafetyGrillsDimensionsPage(),
          settings: settings,
        );
      case fabricatorSafetyGrillsEstimate:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: FabricatorSafetyGrillsEstimatePage(
            estimateName:
                RouteArgs.string(args, 'estimateName') ?? 'Railings & Grills',
            lengthText: RouteArgs.string(args, 'length') ?? '0',
            heightText: RouteArgs.string(args, 'height') ?? '0',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            flowLabel: RouteArgs.string(args, 'flowLabel'),
            materialPricePerSqft:
                RouteArgs.doubleValue(args, 'materialPricePerSqft'),
            productId: RouteArgs.string(args, 'productId'),
            estimateSessionId: RouteArgs.intValue(args, 'estimateSessionId'),
            estimateDesignId: RouteArgs.string(args, 'estimateDesignId'),
            folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          ),
          settings: settings,
        );
      case fabricatorMainGateEstimate:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: FabricatorMainGateEstimatePage(
            estimateName:
                RouteArgs.string(args, 'estimateName') ?? 'Main Gate',
            lengthText: RouteArgs.string(args, 'length') ?? '0',
            heightText: RouteArgs.string(args, 'height') ?? '0',
            pillarOption: RouteArgs.string(args, 'pillarOption') ??
                'Without MS Pillar',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            flowLabel: RouteArgs.string(args, 'flowLabel'),
            materialPricePerSqft:
                RouteArgs.doubleValue(args, 'materialPricePerSqft'),
            folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          ),
          settings: settings,
        );
      case fabricatorInspirationGallery:
        return _buildRoute(
          child: const FabricatorInspirationGalleryPage(),
          settings: settings,
        );
      case fabricatorInspirationProductDetails:
        return _buildRoute(
          child: FabricatorInspirationProductDetailsPage(
            routeArguments: RouteArgs.fromObject(settings.arguments),
          ),
          settings: settings,
        );
      case fabricatorWindowEstimate:
        return _buildRoute(
          child: const FabricatorWindowEstimatePage(),
          settings: settings,
        );
      case fabricatorWindowEstimateDetails:
        return _buildRoute(
          child: const FabricatorWindowEstimateDetailsPage(),
          settings: settings,
        );
      case fabricatorWindowEstimateType:
        return _buildRoute(
          child: const FabricatorWindowEstimateTypePage(),
          settings: settings,
        );
      case fabricatorWindowEstimateSummary:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: FabricatorWindowEstimateSummaryPage(
            designId: RouteArgs.string(args, 'designId') ?? 'window-design',
            title: RouteArgs.string(args, 'title') ?? 'Window Design',
            windowEstimates: RouteArgs.list(args, 'windowEstimates'),
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            materialType: RouteArgs.string(args, 'materialType') ?? 'UPVC',
            folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          ),
          settings: settings,
        );
      case fabricatorEstimatePreview:
        final args = RouteArgs.fromObject(settings.arguments);
        return _buildRoute(
          child: FabricatorEstimatePreviewPage(
            designId: RouteArgs.string(args, 'designId') ?? 'window-design',
            title: RouteArgs.string(args, 'title') ?? 'Window Estimate',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            dateText: RouteArgs.string(args, 'dateText'),
          ),
          settings: settings,
        );
      case fabricatorNotification:
        return _buildRoute(
          child: const FabricatorNotificationPage(),
          settings: settings,
        );
      case fabricatorMessages:
        return _buildRoute(
          child: const FabricatorMessagesPage(),
          settings: settings,
        );
      case fabricatorEstimates:
        return _buildRoute(
          child: const FabricatorEstimatesPage(),
          settings: settings,
        );
      case fabricatorProjects:
        return _buildRoute(
          child: const FabricatorProjectsPage(),
          settings: settings,
        );
      case fabricatorProfile:
        return _buildRoute(
          child: const FabricatorProfilePage(),
          settings: settings,
        );
      case fabricatorEditProfile:
        return _buildRoute(
          child: const FabricatorEditProfilePage(),
          settings: settings,
        );
      case fabricatorHelp:
        return _buildRoute(
          child: const FabricatorHelpPage(),
          settings: settings,
        );
      case fabricatorLiveChat:
        return _buildRoute(
          child: const FabricatorLiveChatPage(),
          settings: settings,
        );
      case fabricatorBidChat:
        return _buildRoute(
          child: const FabricatorBidChatPage(),
          settings: settings,
        );
      case fabricatorProjectBids:
        return _buildRoute(
          child: const FabricatorProjectBidsPage(),
          settings: settings,
        );
      case fabricatorSubmitBid:
        return _buildRoute(
          child: FabricatorSubmitBidPage(
            projectId:
                (settings.arguments as Map?)?['projectId']?.toString() ?? '',
            customerBudget: _intFromRouteArgs(
              (settings.arguments as Map?)?['customerBudget'],
              fallback: 0,
            ),
            projectTitle:
                (settings.arguments as Map?)?['projectTitle']?.toString() ??
                'Project',
          ),
          settings: settings,
        );
      case fabricatorViewSubmittedBid:
        return _buildRoute(
          child: FabricatorSubmitBidPage(
            projectId:
                (settings.arguments as Map?)?['projectId']?.toString() ?? '',
            customerBudget: _intFromRouteArgs(
              (settings.arguments as Map?)?['customerBudget'],
              fallback: 0,
            ),
            projectTitle:
                (settings.arguments as Map?)?['projectTitle']?.toString() ??
                'Project',
            readOnly: true,
          ),
          settings: settings,
        );
      case fabricatorMainGate:
        return _buildRoute(
          child: const FabricatorSafetyGrillsPage(),
          settings: RouteSettings(
            name: settings.name,
            arguments: const {'flowKind': 'mainGate', 'flowLabel': 'Main Gate'},
          ),
        );
      case fabricatorWindowsEstimate:
        return _buildRoute(
          child: const FabricatorWindowEstimatePage(),
          settings: settings,
        );
      default:
        return _buildRoute(child: const SplashPage(), settings: settings);
    }
  }
}

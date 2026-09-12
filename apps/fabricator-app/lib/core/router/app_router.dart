import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/logging/route_logging.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/navigation/route_args_scope.dart';
import 'package:app/core/router/route_names.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/router/route_guards.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/presentation/pages/change_password_page.dart';
import 'package:app/features/auth/domain/entities/startup_target.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/presentation/pages/fabricator_approval_pending_page.dart';
import 'package:app/features/auth/presentation/pages/fabricator_verification_page.dart';
import 'package:app/features/auth/presentation/pages/architect_verification_page.dart';
import 'package:app/features/auth/presentation/pages/architect_approval_pending_page.dart';
import 'package:app/features/auth/presentation/widgets/architect_auth_gate.dart';
import 'package:app/features/auth/presentation/pages/login_signup_page_five_otp_verification.dart';
import 'package:app/features/auth/presentation/pages/login_signup_page_four_phone_number.dart';
import 'package:app/features/auth/presentation/pages/login_signup_page_one.dart';
import 'package:app/features/auth/presentation/pages/login_signup_page_six_sign_in.dart';
// Kept for future reuse when the dedicated sign-up form is restored.
// import 'package:app/features/auth/presentation/pages/login_signup_page_three_sign_up_form.dart';
import 'package:app/features/auth/presentation/pages/reset_password_page.dart';
import 'package:app/features/auth/presentation/pages/onboarding_page_two.dart';
import 'package:app/features/auth/presentation/pages/role_selection_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_profile_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_projects_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_workspace_shell_page.dart';
import 'package:app/features/auth/presentation/pages/splash_page.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_protected_route_gate.dart';
import 'package:app/features/estimates/aluminum_panels/presentation/pages/fabricator_aluminum_panels_design_page.dart';
import 'package:app/features/estimates/aluminum_panels/presentation/pages/fabricator_aluminum_panels_details_page.dart';
import 'package:app/features/estimates/aluminum_panels/presentation/pages/fabricator_aluminum_panels_page.dart';
import 'package:app/features/estimates/aluminum_panels/presentation/pages/fabricator_aluminum_panels_summary_page.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_route_payloads.dart';
import 'package:app/features/profile/presentation/pages/fabricator_edit_profile_page.dart';
import 'package:app/features/estimates/preview/presentation/pages/fabricator_estimate_preview_page.dart';
import 'package:app/features/estimates/saved_estimates/presentation/pages/fabricator_estimates_page.dart';
import 'package:app/features/messaging/presentation/pages/fabricator_help_page.dart';
import 'package:app/features/inspiration_gallery/presentation/pages/fabricator_inspiration_gallery_page.dart';
import 'package:app/features/inspiration_gallery/presentation/pages/fabricator_inspiration_product_details_page.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_product_details_cubit.dart';
import 'package:app/features/shell/presentation/pages/fabricator_interface_page.dart';
import 'package:app/features/shell/presentation/pages/fabricator_lets_calculate_doors_gate_page.dart';
import 'package:app/features/shell/presentation/pages/fabricator_lets_calculate_page.dart';
import 'package:app/features/messaging/presentation/pages/fabricator_live_chat_page.dart';
import 'package:app/features/estimates/main_gate/presentation/pages/fabricator_main_gate_estimate_page.dart';
import 'package:app/features/messaging/presentation/pages/fabricator_messages_page.dart';
import 'package:app/features/messaging/presentation/pages/fabricator_public_lead_chat_page.dart';
import 'package:app/features/notifications/presentation/pages/fabricator_notification_page.dart';
import 'package:app/features/past_projects/presentation/pages/fabricator_edit_past_project_page.dart';
import 'package:app/features/past_projects/presentation/pages/fabricator_past_project_details_page.dart';
import 'package:app/features/past_projects/presentation/pages/fabricator_past_projects_page.dart';
import 'package:app/features/profile/presentation/pages/fabricator_my_profile_page.dart';
import 'package:app/features/profile/presentation/pages/fabricator_public_profile_page.dart';
import 'package:app/features/profile/presentation/pages/fabricator_profile_settings_page.dart';
import 'package:app/features/subscription/presentation/pages/fabricator_subscription_plans_page.dart';
import 'package:app/features/subscription/presentation/pages/architect_subscription_page.dart';
import 'package:app/features/bid_projects/presentation/pages/fabricator_project_bids_page.dart';
import 'package:app/features/shell/presentation/pages/fabricator_projects_page.dart';
import 'package:app/features/estimates/safety_grills/presentation/pages/fabricator_safety_grills_dimensions_page.dart';
import 'package:app/features/estimates/safety_grills/presentation/pages/fabricator_safety_grills_estimate_page.dart';
import 'package:app/features/estimates/safety_grills/presentation/pages/fabricator_safety_grills_page.dart';
import 'package:app/features/estimates/safety_grills/presentation/pages/fabricator_safety_grills_style_page.dart';
import 'package:app/features/shell/presentation/pages/fabricator_space_designer_page.dart';
import 'package:app/features/bid_projects/presentation/pages/fabricator_submit_bid_page.dart';
import 'package:app/features/shell/presentation/pages/fabricator_visualize_page.dart';
import 'package:app/features/estimates/wardrobe_panels/presentation/pages/fabricator_wardrobe_panels_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/fabricator_window_estimate_details_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/fabricator_window_estimate_summary_page.dart';
import 'package:app/features/estimates/windows/presentation/pages/fabricator_window_estimate_type_page.dart';
import 'package:app/features/bid_projects/presentation/pages/fabricator_bid_chat_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:app/core/di/injector.dart';

class AppRouter {
  static String routeForStartupDestination(StartupDestination destination) {
    final isArchitect =
        normalizeStartupAuthRole(
          LocalStorageService.instance.selectedAuthRole,
        ) ==
        'architect';
    return switch (destination) {
      StartupDestination.onboarding => onboardingTwo,
      StartupDestination.roleSelection => roleSelection,
      StartupDestination.homePreview =>
        isArchitect ? architectWorkspace : fabricatorInterface,
      StartupDestination.phoneEntry =>
        isArchitect ? loginSignupFourPhoneNumber : fabricatorInterface,
      StartupDestination.otpVerification =>
        isArchitect ? loginSignupFiveOtpVerification : fabricatorInterface,
    };
  }

  static const splash = RouteNames.splash;
  static const onboardingTwo = RouteNames.onboardingTwo;
  static const roleSelection = RouteNames.roleSelection;
  static const architectWorkspace = RouteNames.architectWorkspace;
  static const architectDashboard = RouteNames.architectDashboard;
  static const architectProjects = RouteNames.architectProjects;
  static const architectProfile = RouteNames.architectProfile;
  static const loginSignupOne = RouteNames.loginSignupOne;
  static const loginSignupThreeSignUpForm =
      RouteNames.loginSignupThreeSignUpForm;
  static const loginSignupFourPhoneNumber =
      RouteNames.loginSignupFourPhoneNumber;
  static const loginSignupFiveOtpVerification =
      RouteNames.loginSignupFiveOtpVerification;
  static const loginSignupSixSignIn = RouteNames.loginSignupSixSignIn;
  static const architectSignIn = loginSignupSixSignIn;
  static const resetPassword = RouteNames.resetPassword;
  static const changePassword = RouteNames.changePassword;
  static const fabricatorVerification = RouteNames.fabricatorVerification;
  static const architectVerification = RouteNames.architectVerification;
  static const architectApprovalPending = RouteNames.architectApprovalPending;
  static const fabricatorApprovalPending = RouteNames.fabricatorApprovalPending;
  static const fabricatorInterface = RouteNames.fabricatorInterface;
  static const fabricatorLetsCalculate = RouteNames.fabricatorLetsCalculate;
  static const fabricatorLetsCalculateDoorsGate =
      RouteNames.fabricatorLetsCalculateDoorsGate;
  static const fabricatorWardrobePanels = RouteNames.fabricatorWardrobePanels;
  static const fabricatorAluminumPanels = RouteNames.fabricatorAluminumPanels;
  static const fabricatorAluminumPanelsDetails =
      RouteNames.fabricatorAluminumPanelsDetails;
  static const fabricatorAluminumPanelsDesign =
      RouteNames.fabricatorAluminumPanelsDesign;
  static const fabricatorAluminumPanelsSummary =
      RouteNames.fabricatorAluminumPanelsSummary;
  static const fabricatorSpaceDesigner = RouteNames.fabricatorSpaceDesigner;
  static const fabricatorSafetyGrills = RouteNames.fabricatorSafetyGrills;
  static const fabricatorSafetyGrillsStyle =
      RouteNames.fabricatorSafetyGrillsStyle;
  static const fabricatorSafetyGrillsDimensions =
      RouteNames.fabricatorSafetyGrillsDimensions;
  static const fabricatorSafetyGrillsEstimate =
      RouteNames.fabricatorSafetyGrillsEstimate;
  static const fabricatorMainGateEstimate =
      RouteNames.fabricatorMainGateEstimate;
  static const fabricatorInspirationGallery =
      RouteNames.fabricatorInspirationGallery;
  static const fabricatorInspirationProductDetails =
      RouteNames.fabricatorInspirationProductDetails;
  static const fabricatorFullScreenImageGallery =
      RouteNames.fabricatorFullScreenImageGallery;
  static const fabricatorWindowEstimate = RouteNames.fabricatorWindowEstimate;
  static const fabricatorWindowEstimateDetails =
      RouteNames.fabricatorWindowEstimateDetails;
  static const fabricatorWindowEstimateType =
      RouteNames.fabricatorWindowEstimateType;
  static const fabricatorWindowEstimateSummary =
      RouteNames.fabricatorWindowEstimateSummary;
  static const fabricatorEstimatePreview = RouteNames.fabricatorEstimatePreview;
  static const fabricatorNotification = RouteNames.fabricatorNotification;
  static const fabricatorNotifications = RouteNames.fabricatorNotifications;
  static const fabricatorMessages = RouteNames.fabricatorMessages;
  static const fabricatorEstimates = RouteNames.fabricatorEstimates;
  static const fabricatorProjects = RouteNames.fabricatorProjects;
  static const fabricatorProfile = RouteNames.fabricatorProfile;
  static const fabricatorMyProfile = RouteNames.fabricatorMyProfile;
  static const fabricatorPublicProfile = RouteNames.fabricatorPublicProfile;
  static const fabricatorSubscriptionPlans =
      RouteNames.fabricatorSubscriptionPlans;
  static const fabricatorSubscriptionPayment =
      RouteNames.fabricatorSubscriptionPayment;
  static const architectSubscription = RouteNames.architectSubscription;
  static const String fabricatorProfilePopRouteKey = 'profilePopRoute';
  static const String fabricatorProfileUserIdKey = 'profileUserId';
  static const String fabricatorProfileReadOnlyKey = 'profileReadOnly';
  static const String fabricatorPopRouteKey = 'fabricatorPopRoute';
  static const fabricatorEditProfile = RouteNames.fabricatorEditProfile;
  static const fabricatorPastProjects = RouteNames.fabricatorPastProjects;
  static const fabricatorPastProjectDetails =
      RouteNames.fabricatorPastProjectDetails;
  static const fabricatorEditPastProject = RouteNames.fabricatorEditPastProject;
  static const fabricatorHelp = RouteNames.fabricatorHelp;
  static const fabricatorLiveChat = RouteNames.fabricatorLiveChat;
  static const fabricatorPublicLeadChat = RouteNames.fabricatorPublicLeadChat;
  static const fabricatorBidChat = RouteNames.fabricatorBidChat;
  static const fabricatorProjectBids = RouteNames.fabricatorProjectBids;
  static const fabricatorSubmitBid = RouteNames.fabricatorSubmitBid;
  static const fabricatorViewSubmittedBid =
      RouteNames.fabricatorViewSubmittedBid;
  static const fabricatorMainGate = RouteNames.fabricatorMainGate;
  static const fabricatorWindowsEstimate = RouteNames.fabricatorWindowsEstimate;
  static const fabricatorSafetyGrillsHub = RouteNames.fabricatorSafetyGrillsHub;
  static const fabricatorWardrobePanelsHub =
      RouteNames.fabricatorWardrobePanelsHub;

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final RouteLoggingCoordinator _routeLogging =
      RouteLoggingCoordinator.instance;

  static final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: splash,
    observers: <NavigatorObserver>[_routeLogging.buildObserver()],
    redirect: (context, state) {
      final destination = AppRouteGuards.redirect(state, isReady: true);
      if (destination != null &&
          destination.isNotEmpty &&
          destination != state.matchedLocation) {
        _routeLogging.logRedirect(state, destination);
      }
      return destination;
    },
    routes: <RouteBase>[
      _route(path: splash, builder: (_) => const SplashPage()),
      _route(path: onboardingTwo, builder: (_) => const OnboardingPageTwo()),
      _route(path: roleSelection, builder: (_) => const RoleSelectionPage()),
      _route(
        path: architectWorkspace,
        builder: (_) => const ArchitectAuthGate(
          allowGuest: true,
          child: ArchitectWorkspaceShellPage(),
        ),
      ),
      _route(
        path: architectDashboard,
        builder: (_) => const ArchitectAuthGate(
          allowGuest: true,
          child: ArchitectWorkspaceShellPage(),
        ),
      ),
      _route(
        path: architectProjects,
        builder: (_) => const DesignerProtectedRouteGate(
          policy: ProfessionalAccessPolicy.verifiedOnly,
          child: ArchitectProjectsPage(),
        ),
      ),
      _route(
        path: architectProfile,
        builder: (_) => const ArchitectProfilePage(),
      ),
      _route(path: loginSignupOne, builder: (_) => const LoginSignupPageOne()),
      // Reserved for future sign-up form restoration.
      // _route(
      //   path: loginSignupThreeSignUpForm,
      //   builder: (_) => const LoginSignupPageThreeSignUpForm(),
      // ),
      _route(
        path: loginSignupFourPhoneNumber,
        builder: (_) => const LoginSignupPageFourPhoneNumber(),
      ),
      _route(
        path: loginSignupFiveOtpVerification,
        builder: (_) => const LoginSignupPageFiveOtpVerification(),
      ),
      _route(
        path: loginSignupSixSignIn,
        builder: (_) => const LoginSignupPageSixSignIn(),
      ),
      _route(path: resetPassword, builder: (_) => const ResetPasswordPage()),
      _route(path: changePassword, builder: (_) => const ChangePasswordPage()),
      _route(
        path: fabricatorVerification,
        builder: (_) =>
            const FabricatorRoleGate(child: FabricatorVerificationPage()),
      ),
      _route(
        path: architectVerification,
        builder: (_) => const ArchitectAuthGate(
          allowRoleUpgrade: true,
          child: ArchitectVerificationPage(),
        ),
      ),
      _route(
        path: architectApprovalPending,
        builder: (_) => const ArchitectAuthGate(
          allowRoleUpgrade: true,
          child: ArchitectApprovalPendingPage(),
        ),
      ),
      _route(
        path: fabricatorApprovalPending,
        builder: (_) =>
            const FabricatorRoleGate(child: FabricatorApprovalPendingPage()),
      ),
      _route(
        path: fabricatorInterface,
        builder: (_) =>
            const FabricatorRoleGate(child: FabricatorInterfacePage()),
      ),
      _route(
        path: fabricatorLetsCalculate,
        builder: (_) => const FabricatorLetsCalculatePage(),
      ),
      _route(
        path: fabricatorLetsCalculateDoorsGate,
        builder: (_) => const FabricatorLetsCalculateDoorsGatePage(),
      ),
      _route(
        path: fabricatorWardrobePanels,
        builder: (_) => const FabricatorWardrobePanelsPage(),
      ),
      _route(
        path: fabricatorAluminumPanels,
        builder: (_) => const FabricatorAluminumPanelsPage(),
      ),
      _route(
        path: fabricatorAluminumPanelsDetails,
        builder: (_) => const FabricatorAluminumPanelsDetailsPage(),
      ),
      _route(
        path: fabricatorAluminumPanelsDesign,
        builder: (_) => const FabricatorAluminumPanelsDesignPage(),
      ),
      _route(
        path: fabricatorAluminumPanelsSummary,
        builder: (state) {
          final args = _args(state);
          return FabricatorAluminumPanelsSummaryPage(
            designId:
                RouteArgs.string(args, 'designId') ?? 'aluminum-panel-design',
            title: RouteArgs.string(args, 'title') ?? 'Aluminum Panel Design',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            flowLabel: RouteArgs.string(args, 'flowLabel') ?? 'Aluminum Panels',
            productId: RouteArgs.string(args, 'productId'),
            lengthText: RouteArgs.string(args, 'length') ?? '0',
            heightText: RouteArgs.string(args, 'height') ?? '0',
            panelCount: RouteArgs.intValue(args, 'panelCount') ?? 1,
            folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          );
        },
      ),
      _route(
        path: fabricatorSpaceDesigner,
        builder: (_) => const FabricatorSpaceDesignerPage(),
      ),
      _route(
        path: fabricatorSafetyGrills,
        builder: (_) => const FabricatorSafetyGrillsPage(),
      ),
      _route(
        path: fabricatorSafetyGrillsStyle,
        builder: (_) => const FabricatorSafetyGrillsStylePage(),
      ),
      _route(
        path: fabricatorSafetyGrillsDimensions,
        builder: (_) => const FabricatorSafetyGrillsDimensionsPage(),
      ),
      _route(
        path: fabricatorSafetyGrillsEstimate,
        builder: (state) {
          final args = _args(state);
          return FabricatorSafetyGrillsEstimatePage(
            estimateName:
                RouteArgs.string(args, 'estimateName') ?? 'Railings & Grills',
            lengthText: RouteArgs.string(args, 'length') ?? '0',
            heightText: RouteArgs.string(args, 'height') ?? '0',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            flowLabel: RouteArgs.string(args, 'flowLabel'),
            materialPricePerSqft: RouteArgs.doubleValue(
              args,
              'materialPricePerSqft',
            ),
            productId: RouteArgs.string(args, 'productId'),
            estimateSessionId: RouteArgs.intValue(args, 'estimateSessionId'),
            estimateDesignId: RouteArgs.string(args, 'estimateDesignId'),
            folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          );
        },
      ),
      _route(
        path: fabricatorMainGateEstimate,
        builder: (state) {
          final args = _args(state);
          return FabricatorMainGateEstimatePage(
            productId: RouteArgs.string(args, 'productId'),
            estimateName: RouteArgs.string(args, 'estimateName') ?? 'Main Gate',
            lengthText: RouteArgs.string(args, 'length') ?? '0',
            heightText: RouteArgs.string(args, 'height') ?? '0',
            pillarOption:
                RouteArgs.string(args, 'pillarOption') ?? 'Without MS Pillar',
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            flowLabel: RouteArgs.string(args, 'flowLabel'),
            materialPricePerSqft: RouteArgs.doubleValue(
              args,
              'materialPricePerSqft',
            ),
            folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          );
        },
      ),
      _route(
        path: fabricatorInspirationGallery,
        builder: (state) => BlocProvider<InspirationGalleryCubit>(
          create: (_) => getIt<InspirationGalleryCubit>()
            ..initialize(
              InspirationGalleryRoutePayload.fromObject(state.extra),
            ),
          child: const FabricatorInspirationGalleryPage(),
        ),
      ),
      _route(
        path: fabricatorInspirationProductDetails,
        builder: (state) {
          final payload = InspirationProductDetailsRoutePayload.fromObject(
            state.extra,
          );
          return BlocProvider<InspirationProductDetailsCubit>(
            create: (_) =>
                getIt<InspirationProductDetailsCubit>()..initialize(payload),
            child: const FabricatorInspirationProductDetailsPage(),
          );
        },
      ),
      _route(
        path: fabricatorFullScreenImageGallery,
        builder: (state) {
          final payload = FullScreenImageGalleryRoutePayload.fromObject(
            state.extra,
          );
          return FabricatorFullScreenImageGalleryPage(
            images: payload.images,
            initialIndex: payload.initialIndex,
            title: payload.title,
            fallbackAsset: payload.fallbackAsset,
          );
        },
      ),
      _route(
        path: fabricatorWindowEstimate,
        builder: (_) => const FabricatorWindowEstimatePage(),
      ),
      _route(
        path: fabricatorWindowEstimateDetails,
        builder: (_) => const FabricatorWindowEstimateDetailsPage(),
      ),
      _route(
        path: fabricatorWindowEstimateType,
        builder: (_) => const FabricatorWindowEstimateTypePage(),
      ),
      _route(
        path: fabricatorWindowEstimateSummary,
        builder: (state) {
          final args = _args(state);
          return FabricatorWindowEstimateSummaryPage(
            designId: RouteArgs.string(args, 'designId') ?? 'window-design',
            title: RouteArgs.string(args, 'title') ?? 'Window Design',
            windowEstimates: RouteArgs.list(args, 'windowEstimates'),
            previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
            materialType: RouteArgs.string(args, 'materialType') ?? 'UPVC',
            folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
          );
        },
      ),
      _route(
        path: fabricatorEstimatePreview,
        builder: (state) {
          final payload = EstimatePreviewRoutePayload.fromObject(state.extra);
          return FabricatorEstimatePreviewPage(
            designId: payload.designId,
            title: payload.title,
            previewImageAsset: payload.previewImageAsset,
            dateText: payload.dateText,
          );
        },
      ),
      _route(
        path: fabricatorNotification,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorNotification,
          allowArchitect: true,
          allowVerificationRequired: true,
          allowApprovalPending: true,
          allowApprovalRejected: true,
          title: 'Sign in to view notifications',
          message: 'Sign in with your Get Estimates+ account.',
          routeArguments: _args(state),
          child: FabricatorNotificationPage(
            payload: FabricatorOriginRoutePayload.fromObject(state.extra),
          ),
        ),
      ),
      _route(
        path: fabricatorMessages,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorMessages,
          routeArguments: _args(state),
          child: const FabricatorMessagesPage(),
        ),
      ),
      _route(
        path: fabricatorEstimates,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorEstimates,
          routeArguments: _args(state),
          child: const FabricatorEstimatesPage(),
        ),
      ),
      _route(
        path: fabricatorProjects,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorProjects,
          routeArguments: _args(state),
          child: const FabricatorProjectsPage(),
        ),
      ),
      _route(
        path: fabricatorProfile,
        builder: (_) => const FabricatorProfileSettingsPage(),
      ),
      _route(
        path: fabricatorMyProfile,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorMyProfile,
          routeArguments: _args(state),
          allowVerificationRequired: true,
          allowApprovalPending: true,
          allowApprovalRejected: true,
          child: const FabricatorMyProfilePage(),
        ),
      ),
      _route(
        path: fabricatorSubscriptionPlans,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorSubscriptionPlans,
          routeArguments: _args(state),
          child: const FabricatorSubscriptionPlansPage(),
        ),
      ),
      _route(
        path: fabricatorSubscriptionPayment,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorSubscriptionPayment,
          routeArguments: _args(state),
          child: const FabricatorSubscriptionPlansPage(),
        ),
      ),
      _route(
        path: architectSubscription,
        builder: (_) => const DesignerProtectedRouteGate(
          policy: ProfessionalAccessPolicy.verifiedOnly,
          child: ArchitectSubscriptionPage(),
        ),
      ),
      _route(
        path: fabricatorPublicProfile,
        builder: (state) => FabricatorPublicProfilePage(
          slug: state.pathParameters['slug'] ?? '',
        ),
      ),
      _route(
        path: fabricatorEditProfile,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorEditProfile,
          routeArguments: _args(state),
          allowVerificationRequired: true,
          allowApprovalPending: true,
          allowApprovalRejected: true,
          allowArchitect: true,
          child: FabricatorEditProfilePage(
            isDesigner: _args(state)['professionalRole'] == 'architect',
          ),
        ),
      ),
      _route(
        path: fabricatorPastProjects,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorPastProjects,
          routeArguments: _args(state),
          child: const FabricatorPastProjectsPage(),
        ),
      ),
      _route(
        path: fabricatorPastProjectDetails,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorPastProjectDetails,
          routeArguments: _args(state),
          child: const FabricatorPastProjectDetailsPage(),
        ),
      ),
      _route(
        path: fabricatorEditPastProject,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorEditPastProject,
          routeArguments: _args(state),
          child: const FabricatorEditPastProjectPage(),
        ),
      ),
      _route(path: fabricatorHelp, builder: (_) => const FabricatorHelpPage()),
      _route(
        path: fabricatorLiveChat,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorLiveChat,
          routeArguments: _args(state),
          allowVerificationRequired: true,
          allowApprovalPending: true,
          allowApprovalRejected: true,
          allowArchitect: true,
          child: const FabricatorLiveChatPage(),
        ),
      ),
      _route(
        path: fabricatorPublicLeadChat,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorPublicLeadChat,
          routeArguments: _args(state),
          child: const FabricatorPublicLeadChatPage(),
        ),
      ),
      _route(
        path: fabricatorBidChat,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorBidChat,
          routeArguments: _args(state),
          child: FabricatorBidChatPage(
            payload: BidChatRoutePayload.fromObject(state.extra),
          ),
        ),
      ),
      _route(
        path: fabricatorProjectBids,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorProjectBids,
          routeArguments: _args(state),
          child: const FabricatorProjectBidsPage(),
        ),
      ),
      _route(
        path: fabricatorSubmitBid,
        builder: (state) {
          final payload = SubmitBidRoutePayload.fromObject(state.extra);
          return FabricatorProtectedRouteGate(
            routeName: fabricatorSubmitBid,
            routeArguments: payload.toArgumentsMap(),
            child: FabricatorSubmitBidPage(
              projectId: payload.projectId,
              customerBudget: payload.customerBudget,
              projectTitle: payload.projectTitle,
              readOnly: payload.readOnly,
            ),
          );
        },
      ),
      _route(
        path: fabricatorViewSubmittedBid,
        builder: (state) {
          final payload = SubmitBidRoutePayload.fromObject(
            state.extra,
            readOnly: true,
          );
          return FabricatorProtectedRouteGate(
            routeName: fabricatorViewSubmittedBid,
            routeArguments: payload.toArgumentsMap(),
            child: FabricatorSubmitBidPage(
              projectId: payload.projectId,
              customerBudget: payload.customerBudget,
              projectTitle: payload.projectTitle,
              readOnly: true,
            ),
          );
        },
      ),
      _route(
        path: fabricatorMainGate,
        builder: (state) => RouteArgsScope(
          arguments: const {'flowKind': 'mainGate', 'flowLabel': 'Main Gate'},
          child: const FabricatorSafetyGrillsPage(),
        ),
      ),
      _route(
        path: fabricatorWindowsEstimate,
        builder: (_) => const FabricatorWindowEstimatePage(),
      ),
      _route(
        path: fabricatorWardrobePanelsHub,
        builder: (_) => const FabricatorWardrobePanelsPage(),
      ),
      _route(
        path: fabricatorSafetyGrillsHub,
        builder: (_) => const FabricatorSafetyGrillsPage(),
      ),
      _route(
        path: fabricatorNotifications,
        builder: (state) => FabricatorProtectedRouteGate(
          routeName: fabricatorNotifications,
          allowArchitect: true,
          allowVerificationRequired: true,
          allowApprovalPending: true,
          allowApprovalRejected: true,
          title: 'Sign in to view notifications',
          message: 'Sign in with your Get Estimates+ account.',
          routeArguments: _args(state),
          child: FabricatorNotificationPage(
            payload: FabricatorOriginRoutePayload.fromObject(state.extra),
          ),
        ),
      ),
    ],
  );

  static Map<String, dynamic> _args(GoRouterState state) {
    return RoutePayloadArgs.fromExtra(state.extra);
  }

  static GoRoute _route({
    required String path,
    required Widget Function(GoRouterState state) builder,
  }) {
    return GoRoute(
      path: path,
      name: path,
      pageBuilder: (context, state) {
        final args = _args(state);
        final routeLogState = _routeLogging.ensureNavigationStart(state);
        final child = builder(state);
        final wrappedChild = child is RouteArgsScope
            ? child
            : RouteArgsScope(
                arguments: <String, dynamic>{
                  ...args,
                  'traceId': routeLogState.traceId,
                },
                child: child,
              );
        return CustomTransitionPage<void>(
          key: state.pageKey,
          name: path,
          arguments: routeLogState,
          transitionDuration: const Duration(milliseconds: 280),
          reverseTransitionDuration: const Duration(milliseconds: 280),
          child: wrappedChild,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOut,
              reverseCurve: Curves.easeIn,
            );
            return FadeTransition(opacity: curved, child: child);
          },
        );
      },
    );
  }
}

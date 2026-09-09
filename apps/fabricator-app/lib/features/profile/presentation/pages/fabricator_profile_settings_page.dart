import 'dart:async';

import 'package:app/core/app_footer_version_label.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/usecases/resolve_professional_access_usecase.dart';
import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile_completion.dart';
import 'package:app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:app/features/profile/presentation/widgets/fabricator_profile_photo_widgets.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_subscription_cubit.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class FabricatorProfileSettingsPage extends StatefulWidget {
  const FabricatorProfileSettingsPage({
    super.key,
    this.profileOverride,
    this.roleLabel = 'Fabricator',
    this.authRoleKey = 'fabricator',
    this.onEditProfile,
    this.onLogout,
    this.forceAuthenticated = false,
    this.showBackButton = true,
    this.showBottomNav = true,
    this.subscriptionPlansRouteName = AppRouter.fabricatorSubscriptionPlans,
    this.subscriptionPaymentRouteName,
    this.accessStateOverride,
  });

  /// Allows another provider workspace to use this exact profile surface while
  /// supplying only its own profile data.
  final FabricatorProfile? profileOverride;
  final String roleLabel;
  final String authRoleKey;
  final VoidCallback? onEditProfile;
  final Future<void> Function()? onLogout;
  final bool forceAuthenticated;
  final bool showBackButton;
  final bool showBottomNav;
  final String subscriptionPlansRouteName;
  final String? subscriptionPaymentRouteName;
  final FabricatorAuthAccessState? accessStateOverride;

  @override
  State<FabricatorProfileSettingsPage> createState() =>
      _FabricatorProfileSettingsPageState();
}

class _FabricatorProfileSettingsPageState
    extends State<FabricatorProfileSettingsPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  late Future<FabricatorAuthAccessState> _accessStateFuture;
  StreamSubscription<Object?>? _authSubscription;
  int _sessionRevision = 0;

  @override
  void initState() {
    super.initState();
    _accessStateFuture = _resolveAccessState();
    if (getIt.isRegistered<FabricatorAuthSessionUseCase>()) {
      try {
        _authSubscription = getIt<FabricatorAuthSessionUseCase>()
            .authenticatedUserChanges
            .listen((_) {
              if (!mounted) return;
              final accessStateFuture = _resolveAccessState();
              setState(() {
                _sessionRevision++;
                _accessStateFuture = accessStateFuture;
              });
            });
      } catch (_) {
        // Lightweight widget tests may provide only the synchronous access
        // contract. Production repositories always expose the auth stream.
      }
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<FabricatorAuthAccessState> _resolveAccessState() async {
    if (!getIt.isRegistered<ResolveProfessionalAccessUseCase>()) {
      return getIt<FabricatorAuthSessionUseCase>().currentAccessState();
    }
    final role =
        ProfessionalRole.fromBackend(widget.authRoleKey) ??
        ProfessionalRole.fabricator;
    final resolution = await getIt<ResolveProfessionalAccessUseCase>()(
      role: role,
      policy: ProfessionalAccessPolicy.profileView,
      forceRefresh: true,
    );
    if (resolution.decision == ProfessionalAccessDecision.loginRequired) {
      return FabricatorAuthAccessState.guest;
    }
    return switch (resolution.snapshot.verificationStatus) {
      ProfessionalVerificationStatus.approved =>
        FabricatorAuthAccessState.approved,
      ProfessionalVerificationStatus.pending =>
        FabricatorAuthAccessState.approvalPending,
      ProfessionalVerificationStatus.rejected =>
        FabricatorAuthAccessState.approvalRejected,
      ProfessionalVerificationStatus.notSubmitted ||
      ProfessionalVerificationStatus.unknown =>
        FabricatorAuthAccessState.verificationRequired,
    };
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final traceId = FabricatorLogger.traceId('profile-logout');
    FabricatorLogger.uiAction('profile_logout_tap', <String, Object?>{
      'traceId': traceId,
      'feature': 'profile',
      'routeName': AppRouter.fabricatorProfile,
    });
    final confirmed = await AppMessagePopup.confirm(
      context,
      title: 'Are you sure?',
      message: 'Are you sure you want to log out of your account?',
      confirmLabel: 'Logout',
    );
    FabricatorLogger.uiAction(
      'profile_logout_confirm_result',
      <String, Object?>{
        'traceId': traceId,
        'feature': 'profile',
        'routeName': AppRouter.fabricatorProfile,
        'confirmed': confirmed,
      },
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    // Preserve the last authenticated role so the shared login screen can
    // restore the same sign-in flow after logout.
    await LocalStorageService.instance.setSelectedAuthRole(widget.authRoleKey);
    if (!context.mounted) return;
    FabricatorLogger.uiAction('profile_logout_signout_start', <String, Object?>{
      'traceId': traceId,
      'feature': 'profile',
      'routeName': AppRouter.fabricatorProfile,
    });
    if (widget.onLogout != null) {
      await widget.onLogout!();
    } else {
      await context.read<ProfileCubit>().signOut();
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmed = await AppMessagePopup.confirm(
      context,
      title: 'Are you sure?',
      message: 'Account will be deleted in 7 days if not login again.',
      confirmLabel: 'Delete Account',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    await context.read<ProfileCubit>().requestAccountDeletion();
  }

  void _onProfileBackPressed(
    BuildContext context,
    ProfileRoutePayload payload,
  ) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final popRoute = payload.popRoute;
    if (popRoute != null &&
        popRoute.isNotEmpty &&
        popRoute != AppRouter.fabricatorProfile) {
      context.goNamed(popRoute);
      return;
    }
    context.goNamed(AppRouter.fabricatorInterface);
  }

  @override
  Widget build(BuildContext context) {
    final payload = ProfileRoutePayload.fromObject(
      RouteArgs.fromContext(context),
    );
    final userId = payload.userId?.trim() ?? '';
    final isReadOnlyProfile = payload.readOnly == true || userId.isNotEmpty;

    return FutureBuilder<FabricatorAuthAccessState>(
      future: _accessStateFuture,
      builder: (context, accessSnapshot) {
        final accessState = widget.accessStateOverride ?? accessSnapshot.data;
        final isGuestProfile =
            (!widget.forceAuthenticated ||
                widget.accessStateOverride != null) &&
            !isReadOnlyProfile &&
            accessState == FabricatorAuthAccessState.guest;
        final isLimitedUnverifiedProfile =
            !widget.forceAuthenticated &&
            !isReadOnlyProfile &&
            (accessState == FabricatorAuthAccessState.verificationRequired ||
                accessState == FabricatorAuthAccessState.approvalPending);

        return MultiBlocProvider(
          // Guest providers must not survive login or an account switch.
          key: ValueKey((_sessionRevision, userId, isGuestProfile)),
          providers: [
            BlocProvider(
              create: (_) {
                final cubit = getIt<ProfileCubit>();
                if (!isGuestProfile) {
                  cubit.initialize(userId: userId.isEmpty ? null : userId);
                }
                return cubit;
              },
            ),
            BlocProvider(
              create: (_) {
                final cubit = getIt<FabricatorPastProjectsCubit>();
                if (!isGuestProfile && !isReadOnlyProfile) {
                  cubit.initialize();
                }
                return cubit;
              },
            ),
            BlocProvider(
              create: (_) {
                final cubit = getIt<FabricatorSubscriptionCubit>();
                if (!isGuestProfile && !isReadOnlyProfile) {
                  cubit.start();
                }
                return cubit;
              },
            ),
          ],
          child: BlocConsumer<ProfileCubit, ProfileState>(
            listener: (context, state) async {
              if (state.action == ProfileAction.signedOut && context.mounted) {
                context.read<ProfileCubit>().clearAction();
                context.goNamed(AppRouter.fabricatorInterface);
                return;
              }
              final error = state.error;
              if (error != null && error.isNotEmpty) {
                await AppMessagePopup.show(
                  context,
                  message: error,
                  isError: true,
                );
              }
            },
            builder: (context, state) {
              final projectsState = context
                  .watch<FabricatorPastProjectsCubit>()
                  .state;
              final subscriptionState = context
                  .watch<FabricatorSubscriptionCubit>()
                  .state;
              final theme = Theme.of(context);
              final isDark = theme.brightness == Brightness.dark;
              final dividerColor = isDark
                  ? AppColors.darkBorder.withValues(alpha: 0.9)
                  : const Color.fromRGBO(255, 255, 255, 0.7);
              final textColor = isDark ? AppColors.darkText : Colors.black;
              final profileGradient = isDark
                  ? const [Color(0xFF1F4535), Color(0xFF163227)]
                  : const [Color(0xFF4C8F70), Color(0xFF3A7057)];

              return PopScope(
                canPop: context.canPop(),
                onPopInvokedWithResult: (didPop, result) {
                  if (!didPop) {
                    _onProfileBackPressed(context, payload);
                  }
                },
                child: ResponsivePage(
                  designWidth: _designWidth,
                  designHeight: _designHeight,
                  statusBarForegroundColor: Colors.white,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: profileGradient,
                    ),
                  ),
                  builder: (context, data) {
                    final now = DateTime.now();
                    return Stack(
                      children: [
                        Positioned(
                          top: data.sy(-8),
                          left: 0,
                          child: Container(
                            width: data.width,
                            height: data.sy(445),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0.1105, 1],
                                colors: [
                                  Color.fromRGBO(0, 0, 0, 0.5),
                                  Color.fromRGBO(0, 0, 0, 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            data.sx(16),
                            data.sy(59),
                            data.sx(16),
                            data.fabricatorNavOverlayHeight(context) +
                                data.sy(18),
                          ),
                          child: Column(
                            children: [
                              _buildTopBar(
                                context,
                                data,
                                isReadOnlyProfile,
                                payload,
                              ),
                              SizedBox(height: data.sy(36)),
                              _buildProfileCard(
                                context,
                                data,
                                state: state,
                                isGuestProfile: isGuestProfile,
                                isReadOnlyProfile: isReadOnlyProfile,
                                isLimitedUnverifiedProfile:
                                    isLimitedUnverifiedProfile,
                                pastProjectsCount: projectsState.loading
                                    ? 0
                                    : projectsState.projects.length,
                                hasPaidSubscription:
                                    FabricatorProfileCompletion.isPaidSubscription(
                                      subscriptionState.viewData?.subscription,
                                    ),
                              ),
                              if (isLimitedUnverifiedProfile) ...[
                                SizedBox(height: data.sy(24)),
                                _buildLimitedAccessCard(
                                  context,
                                  data,
                                  accessState: accessState,
                                ),
                              ],
                              if (!isReadOnlyProfile) ...[
                                SizedBox(height: data.sy(24)),
                                _buildSubscriptionCard(
                                  context,
                                  data,
                                  dividerColor,
                                ),
                                SizedBox(height: data.sy(24)),
                                _buildThemeCard(context, data),
                                SizedBox(height: data.sy(24)),
                                _buildHelpCard(context, data, dividerColor),
                                if (!isGuestProfile) ...[
                                  SizedBox(height: data.sy(24)),
                                ],
                              ],
                              if (!isReadOnlyProfile && !isGuestProfile) ...[
                                _buildAccountCard(
                                  context,
                                  data,
                                  textColor,
                                  state,
                                  showDeleteAccount:
                                      !isLimitedUnverifiedProfile,
                                ),
                              ],
                              SizedBox(height: data.sy(60)),
                              Text(
                                AppFooterVersionLabel.line(now),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: data.sp(14).clamp(12.0, 14.0),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              Text(
                                '© ${now.year} Get Estimates',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: data.sp(14).clamp(12.0, 14.0),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: isReadOnlyProfile || !widget.showBottomNav
                              ? const SizedBox.shrink()
                              : FabricatorBottomNav(
                                  data: data,
                                  activeTab: FabricatorNavTab.profile,
                                ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    ResponsivePageData data,
    bool isReadOnlyProfile,
    ProfileRoutePayload payload,
  ) {
    final title = isReadOnlyProfile
        ? '${widget.roleLabel} Profile'
        : 'Profile Settings';
    if (!widget.showBackButton) {
      return SizedBox(
        height: data.sr(27).clamp(24.0, 27.0),
        child: Center(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FabricatorBackTitleHeaderRow.titleStyle(
              data,
              color: Colors.white,
            ),
          ),
        ),
      );
    }
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: title,
      foregroundColor: Colors.white,
      onBack: () => _onProfileBackPressed(context, payload),
    );
  }

  Widget _buildProfileCard(
    BuildContext context,
    ResponsivePageData data, {
    required ProfileState state,
    required bool isGuestProfile,
    required bool isReadOnlyProfile,
    required bool isLimitedUnverifiedProfile,
    required int pastProjectsCount,
    required bool hasPaidSubscription,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.85);
    final textColor = isDark ? AppColors.darkText : Colors.black;

    if (!isGuestProfile && state.loading && state.profile == null) {
      return _glassCard(
        data: data,
        color: cardColor,
        padding: EdgeInsets.all(data.sx(20).clamp(16.0, 20.0)),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: CircularProgressIndicator(
              color: Color(0xFF4C8F70),
              strokeWidth: 2.5,
            ),
          ),
        ),
      );
    }

    final profile = isGuestProfile
        ? const FabricatorProfile(
            userId: '',
            fullName: 'Guest',
            phoneNumber: '',
            email: '',
            about: '',
            workCategoryCode: '',
            workCategoryLabel: '',
            hasPasswordProvider: false,
          )
        : widget.profileOverride ??
              state.profile ??
              const FabricatorProfile(
                userId: '',
                fullName: 'User',
                phoneNumber: '+00 000 0000000',
                email: 'user@example.com',
                about:
                    'Professional fabricator available for residential and commercial projects.',
                workCategoryCode: '',
                workCategoryLabel: '',
                hasPasswordProvider: false,
              );

    return _buildProfileCardContent(
      context,
      data,
      cardColor: cardColor,
      textColor: textColor,
      profile: profile,
      isGuestProfile: isGuestProfile,
      isReadOnlyProfile: isReadOnlyProfile,
      isLimitedUnverifiedProfile: isLimitedUnverifiedProfile,
      profileCompletion: FabricatorProfileCompletion(
        hasAccount: profile.userId.trim().isNotEmpty,
        isVerified: profile.isVerified,
        pastProjectsCount: pastProjectsCount,
        hasPaidSubscription: hasPaidSubscription,
      ),
    );
  }

  Widget _buildProfileCardContent(
    BuildContext context,
    ResponsivePageData data, {
    required Color cardColor,
    required Color textColor,
    required FabricatorProfile profile,
    required bool isGuestProfile,
    required bool isReadOnlyProfile,
    required bool isLimitedUnverifiedProfile,
    required FabricatorProfileCompletion profileCompletion,
  }) {
    return _glassCard(
      data: data,
      color: cardColor,
      padding: EdgeInsets.all(data.sx(16).clamp(12.0, 18.0)),
      child: Column(
        children: [
          Row(
            children: [
              InkWell(
                onTap: isGuestProfile || isReadOnlyProfile
                    ? null
                    : () => context.pushNamed(AppRouter.fabricatorMyProfile),
                borderRadius: BorderRadius.circular(
                  data.sr(58).clamp(52.0, 60.0) / 2,
                ),
                child: Container(
                  width: data.sr(58).clamp(52.0, 60.0),
                  height: data.sr(58).clamp(52.0, 60.0),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                    ),
                  ),
                  child: FabricatorProfileAvatarImage(
                    initials: profile.initials,
                    imageUrl: profile.profileImageUrl,
                    size: data.sr(58).clamp(52.0, 60.0),
                    backgroundColor: Colors.transparent,
                    textColor: Colors.white,
                    placeholderIconColor: Colors.white,
                  ),
                ),
              ),
              SizedBox(width: data.sx(16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontSize: data.sp(18).clamp(16.0, 20.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: data.sy(4)),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: data.sx(12),
                        vertical: data.sy(4),
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGrGradient,
                        borderRadius: BorderRadius.circular(data.sr(8)),
                      ),
                      child: Text(
                        isGuestProfile ? 'Guest' : widget.roleLabel,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(12).clamp(10.0, 12.0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isGuestProfile &&
                  !isReadOnlyProfile &&
                  !isLimitedUnverifiedProfile)
                InkWell(
                  onTap:
                      widget.onEditProfile ??
                      () => context.pushNamed(
                        AppRouter.fabricatorEditProfile,
                        extra: <String, dynamic>{
                          'professionalRole': widget.authRoleKey,
                        },
                      ),
                  borderRadius: BorderRadius.circular(data.sr(8)),
                  child: Padding(
                    padding: EdgeInsets.all(data.sr(2)),
                    child: Icon(
                      Icons.edit_outlined,
                      color: textColor,
                      size: data.sr(18),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: data.sy(16)),
          if (!isGuestProfile && !isReadOnlyProfile) ...[
            _buildProfileCompletionCard(context, data, profileCompletion),
            SizedBox(height: data.sy(16)),
          ],
          Row(
            children: [
              Icon(Icons.phone_outlined, color: textColor, size: data.sr(16)),
              SizedBox(width: data.sx(12)),
              Text(
                profile.displayPhoneNumber,
                style: TextStyle(
                  color: textColor,
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          if (!isGuestProfile && profile.hasWorkCategory) ...[
            SizedBox(height: data.sy(12)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.category_outlined,
                  color: textColor,
                  size: data.sr(16),
                ),
                SizedBox(width: data.sx(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Work category',
                        style: TextStyle(
                          color: textColor.withValues(alpha: 0.72),
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: data.sy(2)),
                      Text(
                        profile.displayWorkCategory,
                        style: TextStyle(
                          color: textColor,
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          if (isReadOnlyProfile || isGuestProfile) ...[
            SizedBox(height: data.sy(12)),
            Row(
              children: [
                Icon(Icons.email_outlined, color: textColor, size: data.sr(16)),
                SizedBox(width: data.sx(12)),
                Expanded(
                  child: Text(
                    profile.displayEmail,
                    style: TextStyle(
                      color: textColor,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: data.sy(18)),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'About',
                style: TextStyle(
                  color: textColor,
                  fontSize: data.sp(16).clamp(14.0, 16.0),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: data.sy(8)),
            Text(
              profile.displayAbout,
              style: TextStyle(
                color: textColor,
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w400,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThemeCard(BuildContext context, ResponsivePageData data) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.85);
    return _glassCard(
      data: data,
      color: cardColor,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(24),
        data.sx(20),
        data.sy(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(context, data, 'Theme Preference'),
          SizedBox(height: data.sy(6)),
          Text(
            'Choose how the app looks across all screens.',
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF6A7282),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: data.sy(16)),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: AppThemeController.instance.themeModeNotifier,
            builder: (context, themeMode, child) {
              return _themeModeSelector(context, data, themeMode);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionCard(
    BuildContext context,
    ResponsivePageData data,
    Color dividerColor,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.85);
    return _glassCard(
      data: data,
      color: cardColor,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(24),
        data.sx(20),
        data.sy(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(context, data, 'Subscription'),
          SizedBox(height: data.sy(16)),
          _rowItem(
            context: context,
            data: data,
            icon: Icons.workspace_premium_outlined,
            title: 'Subscription Plan',
            subtitle: 'Review plans or restore a store subscription',
            trailing: Icons.chevron_right,
            onTap: () => context.pushNamed(
              widget.subscriptionPlansRouteName,
              extra: {
                AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorProfile,
              },
            ),
          ),
          if (widget.subscriptionPaymentRouteName != null) ...[
            Divider(color: dividerColor, height: data.sy(14)),
            _rowItem(
              context: context,
              data: data,
              icon: Icons.receipt_long_outlined,
              title: 'Payment Details',
              subtitle: 'Upload or re-submit your payment screenshot',
              trailing: Icons.chevron_right,
              onTap: () => context.pushNamed(
                widget.subscriptionPaymentRouteName!,
                extra: {
                  AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorProfile,
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProfileCompletionCard(
    BuildContext context,
    ResponsivePageData data,
    FabricatorProfileCompletion profileCompletion,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final completion = profileCompletion.percentage;
    final helperText = completion >= 100
        ? 'Your profile is complete and ready for users.'
        : 'Complete verification, add past projects, and get subscribed.';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.pushNamed(
          AppRouter.fabricatorEditProfile,
          extra: <String, dynamic>{'professionalRole': widget.authRoleKey},
        ),
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(data.sx(14).clamp(12.0, 14.0)),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurfaceElevated
                : const Color.fromRGBO(76, 143, 112, 0.08),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder.withValues(alpha: 0.9)
                  : const Color.fromRGBO(76, 143, 112, 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Profile completion',
                      style: TextStyle(
                        color: isDark ? AppColors.darkText : Colors.black,
                        fontSize: data.sp(13).clamp(12.0, 13.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '$completion%',
                    style: TextStyle(
                      color: const Color(0xFF4C8F70),
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              SizedBox(height: data.sy(10)),
              ClipRRect(
                borderRadius: BorderRadius.circular(data.sr(999)),
                child: LinearProgressIndicator(
                  value: profileCompletion.ratio,
                  minHeight: data.sy(8).clamp(6.0, 8.0),
                  backgroundColor: isDark
                      ? AppColors.darkBorder.withValues(alpha: 0.8)
                      : const Color.fromRGBO(76, 143, 112, 0.12),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF4C8F70),
                  ),
                ),
              ),
              SizedBox(height: data.sy(8)),
              Text(
                helperText,
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF6A7282),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  fontWeight: FontWeight.w400,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLimitedAccessCard(
    BuildContext context,
    ResponsivePageData data, {
    required FabricatorAuthAccessState? accessState,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.85);
    final titleColor = isDark ? AppColors.darkText : Colors.black;
    final bodyColor = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF6A7282);
    final isApprovalPending =
        accessState == FabricatorAuthAccessState.approvalPending;
    return _glassCard(
      data: data,
      color: cardColor,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(18),
        data.sx(20),
        data.sy(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isApprovalPending ? 'Approval pending' : 'Verification required',
            style: TextStyle(
              color: titleColor,
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Text(
            isApprovalPending
                ? 'Your profile stays available so you can review your account and log out, but full profile settings will unlock after admin approval is completed.'
                : 'Your profile stays available so you can review your account and log out, but full profile settings will unlock after verification is completed.',
            style: TextStyle(
              color: bodyColor,
              fontSize: data.sp(13).clamp(12.0, 14.0),
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpCard(
    BuildContext context,
    ResponsivePageData data,
    Color dividerColor,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.85);
    return _glassCard(
      data: data,
      color: cardColor,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(24),
        data.sx(20),
        data.sy(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(context, data, 'Help & Support'),
          SizedBox(height: data.sy(16)),
          _rowItem(
            context: context,
            data: data,
            icon: Icons.help_outline,
            title: 'FAQ',
            subtitle: 'Frequently asked questions',
            trailing: Icons.chevron_right,
            onTap: () => context.pushNamed(
              AppRouter.fabricatorHelp,
              extra: {
                AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorProfile,
                'professionalRole': widget.authRoleKey,
              },
            ),
          ),
          Divider(color: dividerColor, height: data.sy(14)),
          _rowItem(
            context: context,
            data: data,
            icon: Icons.chat_bubble_outline,
            title: 'Contact Support',
            subtitle: 'Get help from our team',
            trailing: Icons.chevron_right,
            onTap: () => _openContactSupport(context),
          ),
          Divider(color: dividerColor, height: data.sy(14)),
          _rowItem(
            context: context,
            data: data,
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            subtitle: 'How your information is handled',
            trailing: Icons.open_in_new,
            onTap: () => _openLegalPage('/privacy-policy/'),
          ),
          Divider(color: dividerColor, height: data.sy(14)),
          _rowItem(
            context: context,
            data: data,
            icon: Icons.gavel_outlined,
            title: 'Terms and Conditions',
            subtitle: 'App, subscription and service terms',
            trailing: Icons.open_in_new,
            onTap: () => _openLegalPage('/terms-conditions/'),
          ),
          Divider(color: dividerColor, height: data.sy(14)),
          _rowItem(
            context: context,
            data: data,
            icon: Icons.manage_accounts_outlined,
            title: 'Account Deletion Information',
            subtitle: 'Deletion timeline and retained data',
            trailing: Icons.open_in_new,
            onTap: () => _openLegalPage('/account-deletion/'),
          ),
        ],
      ),
    );
  }

  Future<void> _openContactSupport(BuildContext context) async {
    final extra = <String, dynamic>{
      AppRouter.fabricatorPopRouteKey: widget.authRoleKey == 'architect'
          ? AppRouter.architectProfile
          : AppRouter.fabricatorProfile,
      'title': '${widget.roleLabel} Support',
      'professionalRole': widget.authRoleKey,
    };
    context.pushNamed(AppRouter.fabricatorLiveChat, extra: extra);
  }

  Future<void> _openLegalPage(String path) async {
    final uri = Uri.parse('https://getestimates.pk$path');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      AppMessagePopup.show(
        context,
        title: 'Page unavailable',
        message: 'Please try again when you have an internet connection.',
      );
    }
  }

  Widget _buildAccountCard(
    BuildContext context,
    ResponsivePageData data,
    Color textColor,
    ProfileState state, {
    bool showDeleteAccount = true,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.85);
    return _glassCard(
      data: data,
      color: cardColor,
      radius: data.sr(18),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _simpleActionRow(
            data: data,
            icon: Icons.logout,
            label: 'Logout',
            labelColor: textColor,
            enabled: !state.processing,
            onTap: () => _confirmLogout(context),
          ),
          if (showDeleteAccount)
            _simpleActionRow(
              data: data,
              icon: Icons.delete_outline,
              label: 'Delete Account',
              labelColor: Colors.red,
              enabled: !state.processing,
              onTap: () => _confirmDeleteAccount(context),
            ),
        ],
      ),
    );
  }

  Widget _glassCard({
    required ResponsivePageData data,
    required Widget child,
    required Color color,
    EdgeInsetsGeometry? padding,
    double? radius,
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius ?? data.sr(25)),
      ),
      child: child,
    );
  }

  Widget _cardTitle(
    BuildContext context,
    ResponsivePageData data,
    String title,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      title,
      style: TextStyle(
        color: isDark ? AppColors.darkText : Colors.black,
        fontSize: data.sp(16).clamp(14.0, 16.0),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _rowItem({
    required BuildContext context,
    required ResponsivePageData data,
    required IconData icon,
    required String title,
    required String subtitle,
    IconData? trailing,
    Widget? trailingWidget,
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? AppColors.darkText : Colors.black;
    return SizedBox(
      height: data.sy(72).clamp(66.0, 74.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(10)),
        child: Row(
          children: [
            Icon(icon, color: color, size: data.sr(16)),
            SizedBox(width: data.sx(12)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: color,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            ?trailingWidget,
            if (trailing != null && trailingWidget == null)
              Icon(trailing, color: color, size: data.sr(18)),
          ],
        ),
      ),
    );
  }

  Widget _simpleActionRow({
    required ResponsivePageData data,
    required IconData icon,
    required String label,
    required Color labelColor,
    required bool enabled,
    VoidCallback? onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: data.sy(52).clamp(48.0, 54.0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          splashColor: labelColor.withValues(alpha: 0.08),
          highlightColor: labelColor.withValues(alpha: 0.04),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: labelColor.withValues(alpha: enabled ? 1 : 0.45),
                  size: data.sr(16),
                ),
                SizedBox(width: data.sx(20)),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: labelColor.withValues(alpha: enabled ? 1 : 0.45),
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (!enabled)
                  SizedBox(
                    width: data.sr(16),
                    height: data.sr(16),
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _themeModeSelector(
    BuildContext context,
    ResponsivePageData data,
    ThemeMode selectedMode,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shellColor = isDark
        ? const Color(0xFF2F2F2F)
        : const Color(0xFFEAF0ED);
    final shellBorder = isDark ? AppColors.darkBorder : AppColors.border;
    final selectedIndex = switch (selectedMode) {
      ThemeMode.light => 0,
      ThemeMode.dark => 1,
      ThemeMode.system => 2,
    };

    return Container(
      padding: EdgeInsets.all(data.sr(6)),
      decoration: BoxDecoration(
        color: shellColor,
        borderRadius: BorderRadius.circular(data.sr(22)),
        border: Border.all(color: shellBorder.withValues(alpha: 0.9)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = (constraints.maxWidth - data.sx(12)) / 3;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: selectedIndex * itemWidth,
                top: 0,
                child: Container(
                  width: itemWidth,
                  height: data.sy(72).clamp(66.0, 78.0),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGrGradient,
                    borderRadius: BorderRadius.circular(data.sr(18)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                        spreadRadius: -4,
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _themeChip(
                      context: context,
                      data: data,
                      label: 'Light',
                      subtitle: 'Bright',
                      icon: Icons.light_mode_rounded,
                      mode: ThemeMode.light,
                      selectedMode: selectedMode,
                    ),
                  ),
                  SizedBox(width: data.sx(6)),
                  Expanded(
                    child: _themeChip(
                      context: context,
                      data: data,
                      label: 'Dark',
                      subtitle: 'Night',
                      icon: Icons.dark_mode_rounded,
                      mode: ThemeMode.dark,
                      selectedMode: selectedMode,
                    ),
                  ),
                  SizedBox(width: data.sx(6)),
                  Expanded(
                    child: _themeChip(
                      context: context,
                      data: data,
                      label: 'Auto',
                      subtitle: 'Device',
                      icon: Icons.brightness_auto_rounded,
                      mode: ThemeMode.system,
                      selectedMode: selectedMode,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _themeChip({
    required BuildContext context,
    required ResponsivePageData data,
    required String label,
    required String subtitle,
    required IconData icon,
    required ThemeMode mode,
    required ThemeMode selectedMode,
  }) {
    final isSelected = selectedMode == mode;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(data.sr(18)),
      onTap: () => AppThemeController.instance.setThemeMode(mode),
      child: SizedBox(
        height: data.sy(72).clamp(66.0, 78.0),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          scale: isSelected ? 1 : 0.985,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected
                    ? Colors.white
                    : (isDark ? AppColors.darkText : const Color(0xFF253238)),
                size: data.sr(18).clamp(16.0, 18.0),
              ),
              SizedBox(height: data.sy(6)),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : (isDark ? AppColors.darkText : const Color(0xFF111827)),
                  fontSize: data.sp(13).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
              SizedBox(height: data.sy(2)),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.84)
                      : (isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF6B7280)),
                  fontSize: data.sp(10).clamp(9.0, 10.5),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

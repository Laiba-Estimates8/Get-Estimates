import 'package:app/app/router/app_router.dart';
import 'package:app/features/app_measurement/data/meta_measurement_repository_impl.dart';
import 'package:app/features/app_measurement/presentation/widgets/meta_measurement_preferences.dart';
import 'package:app/core/app_footer_version_label.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart';
import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:app/features/profile/presentation/cubit/homeowner_profile_cubit.dart';
import 'package:app/features/messaging/application/use_cases/open_support_whatsapp_handoff_use_case.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/shared/models/homeowner_auth_access.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeownerProfilePage extends StatefulWidget {
  const HomeownerProfilePage({super.key, this.repository});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  final HomeownerProfileRepositoryContract? repository;

  @override
  State<HomeownerProfilePage> createState() =>
      _HomeownerProfileSettingsPageState();
}

class _HomeownerProfileSettingsPageState extends State<HomeownerProfilePage> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<dynamic>(
      stream: HomeownerAuthSessionUseCase.instance.authenticatedUserChanges,
      initialData: HomeownerAuthSessionUseCase.instance.authenticatedUser,
      builder: (context, snapshot) {
        final user =
            snapshot.data ??
            HomeownerAuthSessionUseCase.instance.authenticatedUser;
        final accessState = HomeownerAuthSessionUseCase.instance
            .currentAccessState(currentUser: user);
        final isGuestProfile = accessState == HomeownerAuthAccessState.guest;
        return BlocProvider(
          key: ValueKey<String>(user?.uid ?? 'guest-homeowner-profile'),
          create: (_) {
            final cubit = HomeownerProfileCubit(
              widget.repository ?? HomeownerProfileRepository(),
            );
            if (!isGuestProfile) {
              cubit.start();
            }
            return cubit;
          },
          child: _HomeownerProfileView(isGuestProfile: isGuestProfile),
        );
      },
    );
  }
}

class _HomeownerProfileView extends StatelessWidget {
  const _HomeownerProfileView({required this.isGuestProfile});

  final bool isGuestProfile;
  static final _openSupportWhatsApp = OpenSupportWhatsAppHandoffUseCase();

  void _logAction(
    String action,
    String route, [
    Map<String, Object?> extra = const <String, Object?>{},
  ]) {
    HomeownerLogger.uiAction(action, <String, Object?>{
      'feature': 'profile',
      'route': route,
      'traceId': HomeownerLogger.activeTraceId,
      ...extra,
    });
  }

  Future<void> _confirmLogout(BuildContext context) async {
    if (isGuestProfile) return;
    _logAction('profile_logout_prompt_open', AppRouter.homeOwnerProfile);
    final confirmed = await AppMessagePopup.confirm(
      context,
      title: 'Are you sure?',
      message: 'Are you sure you want to log out of your account?',
      confirmLabel: 'Logout',
    );
    if (!confirmed || !context.mounted) return;
    _logAction('profile_logout_confirmed', AppRouter.homeOwnerProfile);
    await context.read<HomeownerProfileCubit>().logout();
    if (!context.mounted) return;
    _returnSignedOutUserToHome(context);
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    if (isGuestProfile) return;
    _logAction('profile_delete_prompt_open', AppRouter.homeOwnerProfile);
    final confirmed = await AppMessagePopup.confirm(
      context,
      title: 'Are you sure?',
      message: 'Account will be deleted in 7 days if not login again.',
      confirmLabel: 'Delete Account',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    _logAction('profile_delete_confirmed', AppRouter.homeOwnerProfile);
    await context.read<HomeownerProfileCubit>().deleteAccount();
    if (!context.mounted) return;
    _returnSignedOutUserToHome(context);
  }

  void _returnSignedOutUserToHome(BuildContext context) {
    final shell = tryReadHomeOwnerDashboardShellHost(context);
    if (shell != null) {
      shell.selectHomeOwnerMainTab(0);
      return;
    }
    AppRouter.go(context, AppRouter.homeOwnerInterface);
  }

  void _onProfileBackPressed(BuildContext context) {
    _logAction('profile_back_pressed', AppRouter.homeOwnerProfile);
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
      return;
    }
    final args = ModalRoute.of(context)?.settings.arguments;
    String? popRoute;
    if (args is Map) {
      final route = args[AppRouter.homeOwnerProfilePopRouteKey];
      if (route is String &&
          route.isNotEmpty &&
          route != AppRouter.homeOwnerProfile) {
        popRoute = route;
      }
    }
    if (popRoute != null) {
      AppRouter.go(context, popRoute);
      return;
    }
    final shell = tryReadHomeOwnerDashboardShellHost(context);
    if (shell != null) {
      shell.selectHomeOwnerMainTab(0);
      return;
    }
    AppRouter.go(context, AppRouter.homeOwnerInterface);
  }

  Future<void> _openContactSupport(
    BuildContext context,
    HomeownerProfileData profile,
  ) async {
    try {
      await _openSupportWhatsApp(
        homeownerId:
            HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid,
        customerName: profile.name,
      );
    } catch (_) {
      if (!context.mounted) return;
      await AppMessagePopup.show(
        context,
        message: 'WhatsApp could not be opened. Please try again.',
        isError: true,
      );
    }
  }

  HomeownerProfileData _resolvedProfile(HomeownerProfileData? profile) {
    if (isGuestProfile) {
      return const HomeownerProfileData(name: 'Home Owner', phoneNumber: '');
    }
    return profile ??
        const HomeownerProfileData(
          name: 'User',
          phoneNumber: '+00 000 0000000',
        );
  }

  Future<void> _openLogin(BuildContext context) async {
    _logAction('profile_login_pressed', AppRouter.homeOwnerProfile);
    await showModalBottomSheet<HomeownerGuestAuthSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => HomeownerGuestPhoneAuthSheet(
        hostContext: context,
        title: 'Log in to continue',
        message: 'Enter your phone number to continue with OTP.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final profileGradient = isDark
        ? const [Color(0xFF1F4535), Color(0xFF163227)]
        : const [Color(0xFF4C8F70), Color(0xFF3A7057)];

    return BlocListener<HomeownerProfileCubit, HomeownerProfileState>(
      listenWhen: (previous, current) => previous.error != current.error,
      listener: (context, state) async {
        if (state.error != null && state.error!.isNotEmpty) {
          await AppMessagePopup.show(
            context,
            message: state.error!,
            isError: true,
          );
        }
      },
      child: PopScope(
        canPop: canPop,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _onProfileBackPressed(context);
        },
        child: ResponsivePage(
          designWidth: HomeownerProfilePage._designWidth,
          designHeight: HomeownerProfilePage._designHeight,
          statusBarForegroundColor: Colors.white,
          resizeToAvoidBottomInset: false,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: profileGradient,
            ),
          ),
          builder: (context, data) {
            final contentWidth = homeOwnerConstrainedContentWidth(
              data,
              phoneWidthFactor: 0.9,
              tabletWidthFactor: 0.78,
              minWidth: 320.0,
              maxWidth: 640.0,
            );
            final horizontalInset = ((data.width - contentWidth) / 2).clamp(
              16.0,
              72.0,
            );
            final now = DateTime.now();
            return BlocBuilder<HomeownerProfileCubit, HomeownerProfileState>(
              builder: (context, state) {
                final profile = _resolvedProfile(state.profile);

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalInset,
                    data.sy(59),
                    horizontalInset,
                    data.homeOwnerShellNavOverlayHeight(context),
                  ),
                  child: Column(
                    children: [
                      HomeOwnerBackTitleHeaderRow(
                        data: data,
                        title: 'Profile Settings',
                        foregroundColor: Colors.white,
                        onBack: () => _onProfileBackPressed(context),
                      ),
                      SizedBox(height: data.sy(36)),
                      _glassCard(
                        data: data,
                        color: isDark
                            ? AppColors.darkSurface.withValues(alpha: 0.92)
                            : const Color.fromRGBO(255, 255, 255, 0.85),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                InkWell(
                                  onTap: () {
                                    if (isGuestProfile) {
                                      _openLogin(context);
                                      return;
                                    }
                                    _logAction(
                                      'profile_open_my_profile',
                                      AppRouter.homeOwnerMyProfile,
                                    );
                                    AppRouter.push(
                                      context,
                                      AppRouter.homeOwnerMyProfile,
                                    );
                                  },
                                  customBorder: const CircleBorder(),
                                  child: _avatar(
                                    data,
                                    profile.name,
                                    profile.photoUrl,
                                  ),
                                ),
                                SizedBox(width: data.sx(16)),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: isDark
                                              ? AppColors.darkText
                                              : Colors.black,
                                          fontSize: data
                                              .sp(18)
                                              .clamp(16.0, 20.0),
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
                                          borderRadius: BorderRadius.circular(
                                            data.sr(8),
                                          ),
                                        ),
                                        child: Text(
                                          isGuestProfile
                                              ? 'Not signed in'
                                              : 'Home Owner',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: data
                                                .sp(12)
                                                .clamp(10.0, 12.0),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isGuestProfile)
                                  InkWell(
                                    onTap: () {
                                      _logAction(
                                        'profile_open_edit',
                                        AppRouter.homeOwnerEditProfile,
                                      );
                                      AppRouter.push(
                                        context,
                                        AppRouter.homeOwnerEditProfile,
                                      );
                                    },
                                    child: Icon(
                                      Icons.edit_outlined,
                                      color: isDark
                                          ? AppColors.darkText
                                          : Colors.black,
                                      size: data.sr(18),
                                    ),
                                  ),
                              ],
                            ),
                            SizedBox(height: data.sy(16)),
                            if (isGuestProfile)
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: () => _openLogin(context),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primaryGrStart,
                                    foregroundColor: Colors.white,
                                    minimumSize: Size.fromHeight(data.sy(44)),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                    ),
                                  ),
                                  child: const Text('Log in'),
                                ),
                              )
                            else
                              Row(
                                children: [
                                  Icon(
                                    Icons.phone_outlined,
                                    color: isDark
                                        ? AppColors.darkText
                                        : Colors.black,
                                    size: data.sr(16),
                                  ),
                                  SizedBox(width: data.sx(12)),
                                  Expanded(
                                    child: Text(
                                      profile.phoneNumber,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.darkText
                                            : Colors.black,
                                        fontSize: data.sp(14).clamp(12.0, 14.0),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: data.sy(24)),
                      _glassCard(
                        data: data,
                        color: isDark
                            ? AppColors.darkSurface.withValues(alpha: 0.92)
                            : const Color.fromRGBO(255, 255, 255, 0.85),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(context, data, 'Theme Preference'),
                            SizedBox(height: data.sy(6)),
                            Text(
                              'Choose how the app looks across all screens.',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkMutedText
                                    : const Color(0xFF6A7282),
                                fontSize: data.sp(12).clamp(11.0, 12.0),
                              ),
                            ),
                            SizedBox(height: data.sy(16)),
                            ValueListenableBuilder<ThemeMode>(
                              valueListenable:
                                  AppThemeController.instance.themeModeNotifier,
                              builder: (context, themeMode, child) {
                                return _themeModeSelector(
                                  context,
                                  data,
                                  themeMode,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: data.sy(24)),
                      // Subscription plans entry is intentionally hidden for now.
                      // _glassCard(
                      //   data: data,
                      //   color: isDark
                      //       ? AppColors.darkSurface.withValues(alpha: 0.92)
                      //       : const Color.fromRGBO(255, 255, 255, 0.85),
                      //   child: Column(
                      //     crossAxisAlignment: CrossAxisAlignment.start,
                      //     children: [
                      //       _sectionTitle(context, data, 'Subscription'),
                      //       SizedBox(height: data.sy(6)),
                      //       Text(
                      //         'Review premium plans and the card-details flow from your profile.',
                      //         style: TextStyle(
                      //           color: isDark
                      //               ? AppColors.darkMutedText
                      //               : const Color(0xFF6A7282),
                      //           fontSize: data.sp(12).clamp(11.0, 12.0),
                      //         ),
                      //       ),
                      //       SizedBox(height: data.sy(16)),
                      //       _rowItem(
                      //         context: context,
                      //         data: data,
                      //         icon: Icons.workspace_premium_outlined,
                      //         title: 'Subscription Plans',
                      //         subtitle: 'Open plans and card details',
                      //         beforeTap: () => _logAction(
                      //           'profile_open_subscription_plans',
                      //           AppRouter.homeOwnerSubscriptionPlans,
                      //         ),
                      //         onTap: () => AppRouter.push(
                      //           context,
                      //           AppRouter.homeOwnerSubscriptionPlans,
                      //         ),
                      //       ),
                      //     ],
                      //   ),
                      // ),
                      // SizedBox(height: data.sy(24)),
                      _glassCard(
                        data: data,
                        color: isDark
                            ? AppColors.darkSurface.withValues(alpha: 0.92)
                            : const Color.fromRGBO(255, 255, 255, 0.85),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(context, data, 'Help & Support'),
                            if (MetaMeasurementRepositoryImpl
                                .instance
                                .configured)
                              _rowItem(
                                context: context,
                                data: data,
                                icon: Icons.privacy_tip_outlined,
                                title: 'Ad measurement',
                                subtitle: 'Manage sharing with Meta',
                                onTap: () =>
                                    showMetaMeasurementPreferences(context),
                              ),
                            SizedBox(height: data.sy(16)),
                            _rowItem(
                              context: context,
                              data: data,
                              icon: Icons.help_outline,
                              title: 'FAQ',
                              subtitle: 'Frequently asked questions',
                              beforeTap: () => _logAction(
                                'profile_open_help_faq',
                                AppRouter.homeOwnerHelp,
                              ),
                              onTap: () => AppRouter.push(
                                context,
                                AppRouter.homeOwnerHelp,
                              ),
                            ),
                            Divider(
                              color: isDark
                                  ? AppColors.darkBorder.withValues(alpha: 0.9)
                                  : const Color.fromRGBO(255, 255, 255, 0.7),
                              height: data.sy(14),
                            ),
                            _rowItem(
                              context: context,
                              data: data,
                              icon: Icons.chat_bubble_outline,
                              title: 'Contact Support',
                              subtitle: 'Get help from our team',
                              beforeTap: () => _logAction(
                                'profile_open_support_chat',
                                AppRouter.homeOwnerLiveChat,
                              ),
                              onTap: () =>
                                  _openContactSupport(context, profile),
                            ),
                          ],
                        ),
                      ),
                      if (!isGuestProfile) ...[
                        SizedBox(height: data.sy(24)),
                        _glassCard(
                          data: data,
                          color: isDark
                              ? AppColors.darkSurface.withValues(alpha: 0.92)
                              : const Color.fromRGBO(255, 255, 255, 0.85),
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _simpleActionRow(
                                data: data,
                                icon: Icons.logout,
                                label: 'Logout',
                                labelColor: isDark
                                    ? AppColors.darkText
                                    : Colors.black,
                                onTap: state.processing
                                    ? null
                                    : () => _confirmLogout(context),
                              ),
                              _simpleActionRow(
                                data: data,
                                icon: Icons.delete_outline,
                                label: 'Delete Account',
                                labelColor: Colors.red,
                                onTap: state.processing
                                    ? null
                                    : () => _confirmDeleteAccount(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                      SizedBox(height: data.sy(60)),
                      Text(
                        AppFooterVersionLabel.line(now),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                        ),
                      ),
                      Text(
                        '© ${now.year} Get Estimates',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _avatar(ResponsivePageData data, String name, String photoUrl) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    var initials = 'U';
    if (parts.isNotEmpty) {
      initials = parts.first.substring(0, 1).toUpperCase();
      if (parts.length > 1) {
        initials += parts.last.substring(0, 1).toUpperCase();
      }
    }
    return Container(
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
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      child: photoUrl.trim().isNotEmpty
          ? FirestoreImage(
              uri: photoUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              placeholder: _avatarInitials(data, initials),
            )
          : _avatarInitials(data, initials),
    );
  }

  Widget _avatarInitials(ResponsivePageData data, String initials) {
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: data.sp(20).clamp(16.0, 20.0),
        ),
      ),
    );
  }

  Widget _glassCard({
    required ResponsivePageData data,
    required Widget child,
    required Color color,
    EdgeInsetsGeometry? padding,
  }) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(data.sx(16).clamp(12.0, 18.0)),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(data.sr(25)),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(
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
    required VoidCallback onTap,
    VoidCallback? beforeTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? AppColors.darkText : Colors.black;
    return SizedBox(
      height: data.sy(72).clamp(66.0, 74.0),
      child: InkWell(
        onTap: () {
          beforeTap?.call();
          onTap();
        },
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
                    style: TextStyle(color: color, fontWeight: FontWeight.w500),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: color,
                      fontSize: data.sp(12).clamp(11.0, 12.0),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: color, size: data.sr(18)),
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
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: data.sy(52).clamp(48.0, 54.0),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
          child: Row(
            children: [
              Icon(icon, color: labelColor, size: data.sr(16)),
              SizedBox(width: data.sx(20)),
              Text(
                label,
                style: TextStyle(
                  color: labelColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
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
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _themeChip(
                      context,
                      data,
                      'Light',
                      'Bright',
                      Icons.light_mode_rounded,
                      ThemeMode.light,
                      selectedMode,
                    ),
                  ),
                  SizedBox(width: data.sx(6)),
                  Expanded(
                    child: _themeChip(
                      context,
                      data,
                      'Dark',
                      'Night',
                      Icons.dark_mode_rounded,
                      ThemeMode.dark,
                      selectedMode,
                    ),
                  ),
                  SizedBox(width: data.sx(6)),
                  Expanded(
                    child: _themeChip(
                      context,
                      data,
                      'Auto',
                      'Device',
                      Icons.brightness_auto_rounded,
                      ThemeMode.system,
                      selectedMode,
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

  Widget _themeChip(
    BuildContext context,
    ResponsivePageData data,
    String label,
    String subtitle,
    IconData icon,
    ThemeMode mode,
    ThemeMode selectedMode,
  ) {
    final isSelected = selectedMode == mode;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(data.sr(18)),
      onTap: () {
        _logAction(
          'profile_theme_change',
          AppRouter.homeOwnerProfile,
          <String, Object?>{'themeMode': mode.name},
        );
        AppThemeController.instance.setThemeMode(mode);
      },
      child: SizedBox(
        height: data.sy(72).clamp(66.0, 78.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppColors.darkText : const Color(0xFF253238)),
            ),
            SizedBox(height: data.sy(6)),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : (isDark ? AppColors.darkText : const Color(0xFF111827)),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: data.sy(2)),
            Text(
              subtitle,
              style: TextStyle(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.84)
                    : (isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF6B7280)),
                fontSize: data.sp(10).clamp(9.0, 10.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

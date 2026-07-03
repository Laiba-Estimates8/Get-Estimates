import 'package:app/app/router/app_router.dart';
import 'package:app/core/app_footer_version_label.dart';
import 'package:app/core/auth/homeowner_auth_gate.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/data/repositories/authentication_repository.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/presentation/widgets/app_message_popup.dart';
import 'package:app/presentation/widgets/home_owner_back_title_header_row.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomeOwnerProfilePage extends StatefulWidget {
  const HomeOwnerProfilePage({super.key});

  @override
  State<HomeOwnerProfilePage> createState() => _HomeOwnerProfilePageState();
}

class _HomeOwnerProfilePageState extends State<HomeOwnerProfilePage> {
  final AuthenticationRepository _authRepository =
      AuthenticationRepository.instance;
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  Future<void> _confirmLogout() async {
    final confirmed = await AppMessagePopup.confirm(
      context,
      title: 'Are you sure?',
      message: 'Are you sure you want to log out of your account?',
      confirmLabel: 'Logout',
    );
    if (!confirmed || !mounted) return;
    await _performLogout();
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await AppMessagePopup.confirm(
      context,
      title: 'Are you sure?',
      message: 'Account will be deleted in 7 days if not login again.',
      confirmLabel: 'Delete Account',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await _scheduleAccountDeletionAndSignOut();
  }

  Future<void> _performLogout() async {
    appDebugLog('[STARTUP_FLOW] Profile Logout: starting');
    await _authRepository.signOut();
    await LocalStorageService.instance.setIsLoggedIn(false);
    if (!mounted) return;
    appDebugLog(
      '[STARTUP_FLOW] Profile Logout -> '
      'pushNamedAndRemoveUntil(${AppRouter.homeOwnerInterface})',
    );
    await HomeownerAuthGate.goToGuestHome(context);
  }

  Future<void> _scheduleAccountDeletionAndSignOut() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final scheduledFor = DateTime.now().add(const Duration(days: 7));
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'accountDeletionRequestedAt': FieldValue.serverTimestamp(),
        'accountDeletionScheduledFor': Timestamp.fromDate(scheduledFor),
        'accountStatus': 'pending_deletion',
      }, SetOptions(merge: true));
    } catch (e) {
      if (!mounted) return;
      await AppMessagePopup.show(
        context,
        message: 'Could not schedule account deletion. Please try again.',
        isError: true,
      );
      return;
    }

    await _performLogout();
  }

  void _onProfileBackPressed(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
      return;
    }
    final args = ModalRoute.of(context)?.settings.arguments;
    String? popRoute;
    if (args is Map) {
      final r = args[AppRouter.homeOwnerProfilePopRouteKey];
      if (r is String && r.isNotEmpty && r != AppRouter.homeOwnerProfile) {
        popRoute = r;
      }
    }
    if (popRoute != null) {
      nav.pushReplacementNamed(popRoute);
      return;
    }
    final shell = tryReadHomeOwnerDashboardShellHost(context);
    if (shell != null) {
      shell.selectHomeOwnerMainTab(0);
      return;
    }
    nav.pushReplacementNamed(AppRouter.homeOwnerInterface);
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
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
      canPop: canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _onProfileBackPressed(context);
        }
      },
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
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
          final footerVersionLabel = AppFooterVersionLabel.line(now);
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
                  horizontalInset,
                  data.sy(59),
                  horizontalInset,
                  data.homeOwnerShellNavOverlayHeight(context),
                ),
                child: Column(
                  children: [
                    _buildTopBar(context, data),
                    SizedBox(height: data.sy(36)),
                    _buildProfileCard(context, data),
                    SizedBox(height: data.sy(24)),
                    _buildThemeCard(context, data),
                    SizedBox(height: data.sy(24)),
                    _buildHelpCard(context, data, dividerColor),
                    SizedBox(height: data.sy(24)),
                    _buildAccountCard(context, data, textColor),
                    SizedBox(height: data.sy(60)),
                    Text(
                      footerVersionLabel,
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
            ],
          );
        },
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'Profile Settings',
      foregroundColor: Colors.white,
      onBack: () => _onProfileBackPressed(context),
    );
  }

  Widget _buildProfileCard(BuildContext context, ResponsivePageData data) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.85);
    final textColor = isDark ? AppColors.darkText : Colors.black;
    return StreamBuilder<DocumentSnapshot>(
      stream: HomeownerAuthSessionUseCase.instance.authenticatedUser != null
          ? FirebaseFirestore.instance
                .collection('users')
                .doc(HomeownerAuthSessionUseCase.instance.authenticatedUser!.uid)
                .snapshots()
          : null,
      builder: (context, snapshot) {
        String name = 'User';
        String phoneNumber = '+00 000 0000000';

        if (snapshot.hasData && snapshot.data!.exists) {
          final userData = snapshot.data!.data() as Map<String, dynamic>?;
          if (userData != null) {
            final fn =
                userData['fullName'] ??
                userData['name'] ??
                userData['firstName'];
            name = fn?.toString().trim() ?? '';
            phoneNumber =
                userData['phoneNumber'] ??
                userData['phone'] ??
                HomeownerAuthSessionUseCase.instance.authenticatedUser?.phoneNumber ??
                '+00 000 0000000';
          }
        }
        if (name.isEmpty) {
          final dn = HomeownerAuthSessionUseCase
              .instance
              .authenticatedUser
              ?.displayName
              ?.trim();
          if (dn != null && dn.isNotEmpty) name = dn;
        }
        if (name.isEmpty) name = 'User';

        if (phoneNumber == '+00 000 0000000' &&
            HomeownerAuthSessionUseCase.instance.authenticatedUser?.phoneNumber !=
                null) {
          phoneNumber =
              HomeownerAuthSessionUseCase.instance.authenticatedUser!.phoneNumber!;
        }

        String initials = '';
        final parts = name.trim().split(RegExp(r'\s+'));
        if (parts.isNotEmpty) {
          initials += parts.first.isNotEmpty
              ? parts.first[0].toUpperCase()
              : '';
          if (parts.length > 1) {
            initials += parts.last.isNotEmpty
                ? parts.last[0].toUpperCase()
                : '';
          }
        }
        if (initials.isEmpty) initials = 'U';

        return _glassCard(
          data: data,
          color: cardColor,
          padding: EdgeInsets.all(data.sx(16).clamp(12.0, 18.0)),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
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
                    child: Center(
                      child: Text(
                        initials,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(20).clamp(16.0, 20.0),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: data.sx(16)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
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
                            'Home Owner',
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
                  InkWell(
                    onTap: () => Navigator.of(
                      context,
                    ).pushNamed(AppRouter.homeOwnerEditProfile),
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
              Row(
                children: [
                  Icon(
                    Icons.phone_outlined,
                    color: textColor,
                    size: data.sr(16),
                  ),
                  SizedBox(width: data.sx(12)),
                  Text(
                    phoneNumber,
                    style: TextStyle(
                      color: textColor,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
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
            onTap: () =>
                Navigator.of(context).pushNamed(AppRouter.homeOwnerHelp),
          ),
          Divider(color: dividerColor, height: data.sy(14)),
          _rowItem(
            context: context,
            data: data,
            icon: Icons.chat_bubble_outline,
            title: 'Contact Support',
            subtitle: 'Get help from our team',
            trailing: Icons.chevron_right,
            onTap: () =>
                Navigator.of(context).pushNamed(AppRouter.homeOwnerLiveChat),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(
    BuildContext context,
    ResponsivePageData data,
    Color textColor,
  ) {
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
            onTap: _confirmLogout,
          ),
          _simpleActionRow(
            data: data,
            icon: Icons.delete_outline,
            label: 'Delete Account',
            labelColor: Colors.red,
            onTap: _confirmDeleteAccount,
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
            if (trailing != null && trailingWidget == null)
              Icon(trailing, color: color, size: data.sr(18)),
            ?trailingWidget,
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
    VoidCallback? onTap,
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
                  fontSize: data.sp(14).clamp(12.0, 14.0),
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

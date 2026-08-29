import 'package:app/app/router/app_router.dart';
import 'package:app/core/app_footer_version_label.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:app/features/profile/presentation/cubit/homeowner_profile_cubit.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/messaging/application/use_cases/open_support_whatsapp_handoff_use_case.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeownerProfilePage extends StatefulWidget {
  const HomeownerProfilePage({super.key, this.repository});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final HomeownerProfileRepositoryContract? repository;

  @override
  State<HomeownerProfilePage> createState() => _HomeownerProfilePageState();
}

class _HomeownerProfilePageState extends State<HomeownerProfilePage> {
  final _openSupportWhatsApp = OpenSupportWhatsAppHandoffUseCase();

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

  void _returnHome(BuildContext context) {
    final shell = tryReadHomeOwnerDashboardShellHost(context);
    if (shell != null) {
      shell.selectHomeOwnerMainTab(0);
      return;
    }
    AppRouter.go(context, AppRouter.homeOwnerInterface);
  }

  HomeownerProfileData _resolvedProfile(HomeownerProfileData? profile) {
    return profile ??
        const HomeownerProfileData(
          name: 'User',
          phoneNumber: '+00 000 0000000',
          city: '',
        );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await AppMessagePopup.confirm(
      context,
      title: 'Are you sure?',
      message: 'Are you sure you want to log out of your account?',
      confirmLabel: 'Logout',
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    await context.read<HomeownerProfileCubit>().logout();
    if (!context.mounted) {
      return;
    }
    _returnHome(context);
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
    await context.read<HomeownerProfileCubit>().deleteAccount();
    if (!context.mounted) {
      return;
    }
    _returnHome(context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeownerProfileCubit(
        widget.repository ?? HomeownerProfileRepository(),
      )..start(),
      child: BlocListener<HomeownerProfileCubit, HomeownerProfileState>(
        listenWhen: (previous, current) => previous.error != current.error,
        listener: (context, state) async {
          final error = state.error?.trim() ?? '';
          if (error.isEmpty) {
            return;
          }
          await AppMessagePopup.show(context, message: error, isError: true);
        },
        child: ResponsivePage(
          designWidth: HomeownerProfilePage._designWidth,
          designHeight: HomeownerProfilePage._designHeight,
          statusBarForegroundColor: Colors.white,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
            ),
          ),
          builder: (context, data) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final now = DateTime.now();
            return BlocBuilder<HomeownerProfileCubit, HomeownerProfileState>(
              builder: (context, state) {
                final profile = _resolvedProfile(state.profile);
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    data.sx(18),
                    data.sy(59),
                    data.sx(18),
                    data.homeOwnerShellNavOverlayHeight(context),
                  ),
                  child: Column(
                    children: [
                      HomeOwnerBackTitleHeaderRow(
                        data: data,
                        title: 'Profile Settings',
                        foregroundColor: Colors.white,
                        onBack: () => _returnHome(context),
                      ),
                      SizedBox(height: data.sy(30)),
                      _profileCard(
                        context,
                        data,
                        profile: profile,
                        loading: state.loading,
                        processing: state.processing,
                        isDark: isDark,
                      ),
                      SizedBox(height: data.sy(20)),
                      _settingsCard(
                        context,
                        data,
                        title: 'Profile',
                        rows: [
                          _SettingsRowData(
                            icon: Icons.person_outline,
                            title: 'My Profile',
                            subtitle: 'Open your homeowner profile view',
                            onTap: () => AppRouter.push(
                              context,
                              AppRouter.homeOwnerMyProfile,
                            ),
                          ),
                          _SettingsRowData(
                            icon: Icons.edit_outlined,
                            title: 'Edit Profile',
                            subtitle: 'Update your photo, name, and city',
                            onTap: () => AppRouter.push(
                              context,
                              AppRouter.homeOwnerEditProfile,
                            ),
                          ),
                        ],
                        isDark: isDark,
                      ),
                      SizedBox(height: data.sy(20)),
                      _themeCard(context, data, isDark: isDark),
                      SizedBox(height: data.sy(20)),
                      _settingsCard(
                        context,
                        data,
                        title: 'Help & Support',
                        rows: [
                          _SettingsRowData(
                            icon: Icons.help_outline,
                            title: 'FAQ',
                            subtitle: 'Frequently asked questions',
                            onTap: () => AppRouter.push(
                              context,
                              AppRouter.homeOwnerHelp,
                            ),
                          ),
                          _SettingsRowData(
                            icon: Icons.chat_bubble_outline,
                            title: 'Contact Support',
                            subtitle: 'Get help from our team',
                            onTap: () => _openContactSupport(context, profile),
                          ),
                        ],
                        isDark: isDark,
                      ),
                      SizedBox(height: data.sy(20)),
                      _settingsCard(
                        context,
                        data,
                        title: 'Account',
                        rows: [
                          _SettingsRowData(
                            icon: Icons.logout,
                            title: 'Logout',
                            subtitle: 'Sign out of this device',
                            onTap: state.processing
                                ? null
                                : () => _confirmLogout(context),
                            titleColor: isDark
                                ? AppColors.darkText
                                : Colors.black,
                          ),
                          _SettingsRowData(
                            icon: Icons.delete_outline,
                            title: 'Delete Account',
                            subtitle: 'Schedule account deletion',
                            onTap: state.processing
                                ? null
                                : () => _confirmDeleteAccount(context),
                            titleColor: Colors.red,
                          ),
                        ],
                        isDark: isDark,
                      ),
                      SizedBox(height: data.sy(48)),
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

  Widget _profileCard(
    BuildContext context,
    ResponsivePageData data, {
    required HomeownerProfileData profile,
    required bool loading,
    required bool processing,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(18)),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface.withValues(alpha: 0.94)
            : const Color.fromRGBO(255, 255, 255, 0.88),
        borderRadius: BorderRadius.circular(data.sr(24)),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(data.sr(32)),
            onTap: loading || processing
                ? null
                : () => AppRouter.push(context, AppRouter.homeOwnerMyProfile),
            child: _profileAvatar(data, profile),
          ),
          SizedBox(width: data.sx(14)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF101828),
                    fontWeight: FontWeight.w700,
                    fontSize: data.sp(18).clamp(16.0, 19.0),
                  ),
                ),
                SizedBox(height: data.sy(4)),
                Text(
                  profile.phoneNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF667085),
                    fontSize: data.sp(13).clamp(12.0, 13.0),
                  ),
                ),
                if (profile.city.trim().isNotEmpty) ...[
                  SizedBox(height: data.sy(2)),
                  Text(
                    profile.city,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF667085),
                      fontSize: data.sp(13).clamp(12.0, 13.0),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: loading || processing
                ? null
                : () => AppRouter.push(context, AppRouter.homeOwnerMyProfile),
            icon: Icon(
              Icons.chevron_right_rounded,
              color: isDark ? AppColors.darkText : const Color(0xFF344054),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileAvatar(ResponsivePageData data, HomeownerProfileData profile) {
    final parts = profile.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    var initials = 'U';
    if (parts.isNotEmpty) {
      initials = parts.first.substring(0, 1).toUpperCase();
      if (parts.length > 1) {
        initials += parts.last.substring(0, 1).toUpperCase();
      }
    }
    return Container(
      width: data.sr(62).clamp(58.0, 66.0),
      height: data.sr(62).clamp(58.0, 66.0),
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(shape: BoxShape.circle),
      child: profile.photoUrl.trim().isNotEmpty
          ? FirestoreImage(
              uri: profile.photoUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              placeholder: _avatarFallback(initials, data),
            )
          : _avatarFallback(initials, data),
    );
  }

  Widget _avatarFallback(String initials, ResponsivePageData data) {
    return DecoratedBox(
      decoration: const BoxDecoration(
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
            fontWeight: FontWeight.w700,
            fontSize: data.sp(20).clamp(17.0, 20.0),
          ),
        ),
      ),
    );
  }

  Widget _settingsCard(
    BuildContext context,
    ResponsivePageData data, {
    required String title,
    required List<_SettingsRowData> rows,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(16)),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface.withValues(alpha: 0.94)
            : const Color.fromRGBO(255, 255, 255, 0.88),
        borderRadius: BorderRadius.circular(data.sr(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF101828),
              fontWeight: FontWeight.w700,
              fontSize: data.sp(16).clamp(14.0, 16.0),
            ),
          ),
          SizedBox(height: data.sy(10)),
          for (var index = 0; index < rows.length; index++) ...[
            _settingsRow(context, data, rows[index], isDark: isDark),
            if (index != rows.length - 1)
              Divider(
                color: isDark
                    ? AppColors.darkBorder.withValues(alpha: 0.9)
                    : const Color(0xFFE4E7EC),
                height: data.sy(18),
              ),
          ],
        ],
      ),
    );
  }

  Widget _settingsRow(
    BuildContext context,
    ResponsivePageData data,
    _SettingsRowData row, {
    required bool isDark,
  }) {
    final titleColor =
        row.titleColor ??
        (isDark ? AppColors.darkText : const Color(0xFF101828));
    return InkWell(
      onTap: row.onTap,
      borderRadius: BorderRadius.circular(data.sr(14)),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: data.sy(6)),
        child: Row(
          children: [
            Icon(row.icon, color: titleColor, size: data.sr(18)),
            SizedBox(width: data.sx(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                    ),
                  ),
                  SizedBox(height: data.sy(2)),
                  Text(
                    row.subtitle,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF667085),
                      fontSize: data.sp(12).clamp(11.0, 12.0),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? AppColors.darkMutedText : const Color(0xFF98A2B3),
              size: data.sr(18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _themeCard(
    BuildContext context,
    ResponsivePageData data, {
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(16)),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface.withValues(alpha: 0.94)
            : const Color.fromRGBO(255, 255, 255, 0.88),
        borderRadius: BorderRadius.circular(data.sr(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Theme Preference',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF101828),
              fontWeight: FontWeight.w700,
              fontSize: data.sp(16).clamp(14.0, 16.0),
            ),
          ),
          SizedBox(height: data.sy(6)),
          Text(
            'Choose how the app looks across all screens.',
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF6A7282),
              fontSize: data.sp(12).clamp(11.0, 12.0),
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
        HomeownerLogger.uiAction('profile_theme_change', <String, Object?>{
          'feature': 'profile',
          'route': AppRouter.homeOwnerProfile,
          'traceId': HomeownerLogger.activeTraceId,
          'themeMode': mode.name,
        });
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
                  : (isDark ? AppColors.darkText : const Color(0xFF111827)),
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

class _SettingsRowData {
  const _SettingsRowData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? titleColor;
}

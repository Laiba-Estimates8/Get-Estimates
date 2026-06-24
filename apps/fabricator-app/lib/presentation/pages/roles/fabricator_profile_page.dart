import 'package:app/app/router/app_router.dart';
import 'package:app/core/app_footer_version_label.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/presentation/widgets/app_message_popup.dart';
import 'package:app/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class FabricatorProfilePage extends StatefulWidget {
  const FabricatorProfilePage({super.key});

  @override
  State<FabricatorProfilePage> createState() => _FabricatorProfilePageState();
}

class _FabricatorProfilePageState extends State<FabricatorProfilePage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  User? _safeCurrentUser() {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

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
    await FirebaseAuth.instance.signOut();
    await LocalStorageService.instance.setIsLoggedIn(false);
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRouter.loginSignupOne, (route) => false);
  }

  Future<void> _scheduleAccountDeletionAndSignOut() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final scheduledFor = DateTime.now().add(const Duration(days: 7));
    try {
      await FirebaseFirestore.instance.collection('fabricators').doc(user.uid).set({
        'accountDeletionRequestedAt': FieldValue.serverTimestamp(),
        'accountDeletionScheduledFor': Timestamp.fromDate(scheduledFor),
        'accountStatus': 'pending_deletion',
      }, SetOptions(merge: true));
    } catch (_) {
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
      final route = args[AppRouter.fabricatorProfilePopRouteKey];
      if (route is String &&
          route.isNotEmpty &&
          route != AppRouter.fabricatorProfile) {
        popRoute = route;
      }
    }
    if (popRoute != null) {
      nav.pushReplacementNamed(popRoute);
      return;
    }
    nav.pushReplacementNamed(AppRouter.fabricatorInterface);
  }

  @override
  Widget build(BuildContext context) {
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    final argsMap = routeArgs is Map ? routeArgs : const <String, dynamic>{};
    final profileUserId =
        argsMap[AppRouter.fabricatorProfileUserIdKey]?.toString().trim() ?? '';
    final isReadOnlyProfile =
        argsMap[AppRouter.fabricatorProfileReadOnlyKey] == true ||
        profileUserId.isNotEmpty;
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
        if (!didPop) _onProfileBackPressed(context);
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
                  data.fabricatorBottomNavOuterHeight + data.sy(20),
                ),
                child: Column(
                  children: [
                    _buildTopBar(context, data, isReadOnlyProfile),
                    SizedBox(height: data.sy(36)),
                    _buildProfileCard(
                      context,
                      data,
                      profileUserId: profileUserId,
                      isReadOnlyProfile: isReadOnlyProfile,
                    ),
                    if (!isReadOnlyProfile) ...[
                      SizedBox(height: data.sy(24)),
                      _buildThemeCard(context, data),
                      SizedBox(height: data.sy(24)),
                      _buildHelpCard(context, data, dividerColor),
                      SizedBox(height: data.sy(24)),
                      _buildAccountCard(context, data, textColor),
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
                child: isReadOnlyProfile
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
  }

  Widget _buildTopBar(
    BuildContext context,
    ResponsivePageData data,
    bool isReadOnlyProfile,
  ) {
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: isReadOnlyProfile ? 'Fabricator Profile' : 'Profile Settings',
      foregroundColor: Colors.white,
      onBack: () => _onProfileBackPressed(context),
    );
  }

  Widget _buildProfileCard(
    BuildContext context,
    ResponsivePageData data, {
    required String profileUserId,
    required bool isReadOnlyProfile,
  }) {
    final currentUser = _safeCurrentUser();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.85);
    final textColor = isDark ? AppColors.darkText : Colors.black;
    final targetUserId = profileUserId.isNotEmpty
        ? profileUserId
        : currentUser?.uid ?? '';
    Stream<DocumentSnapshot>? profileStream;
    if (targetUserId.isNotEmpty) {
      try {
        profileStream = FirebaseFirestore.instance
            .collection('fabricators')
            .doc(targetUserId)
            .snapshots();
      } catch (_) {
        profileStream = null;
      }
    }

    final fallbackName = currentUser?.displayName?.trim();
    final fallbackPhoneNumber = currentUser?.phoneNumber ?? '+00 000 0000000';
    final fallbackEmail = currentUser?.email?.trim() ?? '';

    if (profileStream == null) {
      return _buildProfileCardContent(
        context,
        data,
        cardColor: cardColor,
        textColor: textColor,
        name: fallbackName?.isNotEmpty == true ? fallbackName! : 'User',
        phoneNumber: fallbackPhoneNumber,
        email: fallbackEmail.isNotEmpty ? fallbackEmail : 'user@example.com',
        about:
            'Professional fabricator available for residential and commercial projects.',
        isReadOnlyProfile: isReadOnlyProfile,
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: profileStream,
      builder: (context, snapshot) {
        var name = fallbackName?.isNotEmpty == true ? fallbackName! : 'User';
        var phoneNumber = fallbackPhoneNumber;
        var email = fallbackEmail;
        var about = '';

        if (snapshot.hasData && snapshot.data!.exists) {
          final userData = snapshot.data!.data() as Map<String, dynamic>?;
          if (userData != null) {
            final fullName =
                userData['fullName'] ?? userData['name'] ?? userData['firstName'];
            name = fullName?.toString().trim() ?? name;
            phoneNumber =
                userData['phoneNumber'] ?? userData['phone'] ?? phoneNumber;
            email = (userData['email'] ?? userData['contactEmail'] ?? email)
                .toString()
                .trim();
            about = (userData['about'] ??
                    userData['bio'] ??
                    userData['description'] ??
                    about)
                .toString()
                .trim();
          }
        }

        if (name.isEmpty) name = 'User';
        if (phoneNumber.isEmpty) phoneNumber = '+00 000 0000000';
        if (email.isEmpty) {
          email =
              '${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '.').replaceAll(RegExp(r'^\.+|\.+$'), '')}@example.com';
        }
        if (about.isEmpty) {
          about =
              'Professional fabricator available for residential and commercial projects.';
        }

        return _buildProfileCardContent(
          context,
          data,
          cardColor: cardColor,
          textColor: textColor,
          name: name,
          phoneNumber: phoneNumber,
          email: email,
          about: about,
          isReadOnlyProfile: isReadOnlyProfile,
        );
      },
    );
  }

  Widget _buildProfileCardContent(
    BuildContext context,
    ResponsivePageData data, {
    required Color cardColor,
    required Color textColor,
    required String name,
    required String phoneNumber,
    required String email,
    required String about,
    required bool isReadOnlyProfile,
  }) {
    var initials = '';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isNotEmpty) {
      initials += parts.first.isNotEmpty ? parts.first[0].toUpperCase() : '';
      if (parts.length > 1) {
        initials += parts.last.isNotEmpty ? parts.last[0].toUpperCase() : '';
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
                        'Fabricator',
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
              if (!isReadOnlyProfile)
                InkWell(
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRouter.fabricatorEditProfile),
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
          if (isReadOnlyProfile) ...[
            SizedBox(height: data.sy(12)),
            Row(
              children: [
                Icon(
                  Icons.email_outlined,
                  color: textColor,
                  size: data.sr(16),
                ),
                SizedBox(width: data.sx(12)),
                Expanded(
                  child: Text(
                    email,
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
              about,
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
            onTap: () => Navigator.of(context).pushNamed(
              AppRouter.fabricatorHelp,
              arguments: {
                AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorProfile,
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
            onTap: () => Navigator.of(context).pushNamed(
              AppRouter.fabricatorLiveChat,
              arguments: {
                AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorProfile,
              },
            ),
          ),
          Divider(color: dividerColor, height: data.sy(14)),
          _rowItem(
            context: context,
            data: data,
            icon: Icons.mail_outline_rounded,
            title: 'Messages',
            subtitle: 'View support conversations',
            trailing: Icons.chevron_right,
            onTap: () => Navigator.of(context).pushNamed(
              AppRouter.fabricatorMessages,
              arguments: {
                AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorProfile,
              },
            ),
          ),
          Divider(color: dividerColor, height: data.sy(14)),
          _rowItem(
            context: context,
            data: data,
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            subtitle: 'View all recent updates',
            trailing: Icons.chevron_right,
            onTap: () => Navigator.of(context).pushNamed(
              AppRouter.fabricatorNotifications,
              arguments: {
                AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorProfile,
              },
            ),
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

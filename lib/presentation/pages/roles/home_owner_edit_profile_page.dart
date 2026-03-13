import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerEditProfilePage extends StatefulWidget {
  const HomeOwnerEditProfilePage({super.key});

  @override
  State<HomeOwnerEditProfilePage> createState() => _HomeOwnerEditProfilePageState();
}

class _HomeOwnerEditProfilePageState extends State<HomeOwnerEditProfilePage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _currentPasswordController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _retypePasswordController;

  bool _obscureCurrent = false;
  bool _obscureNew = true;
  bool _obscureRetype = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: 'John Smith');
    _phoneController = TextEditingController(text: '+84 878 798');
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController(text: 'newPassword123');
    _retypePasswordController = TextEditingController(text: 'newPassword123');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _retypePasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      builder: (context, data) {
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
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
                data.sx(24),
                data.sy(82),
                data.sx(24),
                isKeyboardOpen
                    ? data.sy(24)
                    : bottomNavHeight + data.bottomOffset + data.sy(88),
              ),
              child: Column(
                children: [
                  _buildTopBar(context, data),
                  SizedBox(height: data.sy(34)),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: double.infinity,
                        margin: EdgeInsets.only(top: data.sy(66)),
                        padding: EdgeInsets.fromLTRB(
                          data.sx(22),
                          data.sy(66),
                          data.sx(22),
                          data.sy(36),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(data.sr(25)),
                        ),
                        child: Column(
                          children: [
                            _editableField(
                              data: data,
                              label: 'Your name',
                              icon: Icons.person_outline,
                              controller: _nameController,
                            ),
                            SizedBox(height: data.sy(25)),
                            _editableField(
                              data: data,
                              label: 'Phone number',
                              icon: Icons.phone_android_outlined,
                              controller: _phoneController,
                            ),
                            SizedBox(height: data.sy(25)),
                            _editableField(
                              data: data,
                              label: 'Change password',
                              icon: Icons.vpn_key_outlined,
                              controller: _currentPasswordController,
                              hintText: 'Your current password here',
                              obscureText: _obscureCurrent,
                              suffix: IconButton(
                                onPressed: () {
                                  setState(() => _obscureCurrent = !_obscureCurrent);
                                },
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  _obscureCurrent
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Colors.black.withOpacity(0.65),
                                  size: data.sr(20),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(25)),
                            _editableField(
                              data: data,
                              label: 'New Password',
                              icon: Icons.vpn_key_outlined,
                              controller: _newPasswordController,
                              hintText: '***********',
                              obscureText: _obscureNew,
                              suffix: IconButton(
                                onPressed: () {
                                  setState(() => _obscureNew = !_obscureNew);
                                },
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  _obscureNew
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Colors.black.withOpacity(0.65),
                                  size: data.sr(20),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(25)),
                            _editableField(
                              data: data,
                              label: 'Retype your new password',
                              icon: Icons.vpn_key_outlined,
                              controller: _retypePasswordController,
                              hintText: 'password',
                              obscureText: _obscureRetype,
                              suffix: IconButton(
                                onPressed: () {
                                  setState(() => _obscureRetype = !_obscureRetype);
                                },
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  _obscureRetype
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Colors.black.withOpacity(0.65),
                                  size: data.sr(20),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: data.sr(135).clamp(118.0, 135.0),
                            height: data.sr(135).clamp(118.0, 135.0),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFF2F2F2),
                                width: data.sr(1.5),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                'JD',
                                style: TextStyle(
                                  color: const Color(0xFF7A8391),
                                  fontSize: data.sp(48).clamp(38.0, 48.0),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (!isKeyboardOpen)
              Positioned(
                left: data.sx(32),
                right: data.sx(32),
                bottom: bottomNavHeight + data.bottomOffset + data.sy(14),
                child: SizedBox(
                  height: data.sy(46).clamp(44.0, 48.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF121212),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(data.sr(12)),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text(
                      'Save',
                      style: TextStyle(
                        color: const Color(0xFF121212),
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(14).clamp(13.0, 14.0),
                      ),
                    ),
                  ),
                ),
              ),
            if (!isKeyboardOpen)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _EditProfileBottomNav(data: data),
              ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.of(context).maybePop(),
          borderRadius: BorderRadius.circular(data.sr(10)),
          child: Container(
            width: data.sr(27).clamp(24.0, 27.0),
            height: data.sr(27).clamp(24.0, 27.0),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: data.sr(13).clamp(11.0, 13.0),
              color: Colors.white,
            ),
          ),
        ),
        SizedBox(width: data.sx(12)),
        Expanded(
          child: Text(
            'Your Profile',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: data.sp(28).clamp(22.0, 28.0),
            ),
          ),
        ),
      ],
    );
  }

  Widget _editableField({
    required ResponsivePageData data,
    required String label,
    required IconData icon,
    required TextEditingController controller,
    bool obscureText = false,
    String? hintText,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: data.sp(12).clamp(11.0, 12.0),
          ),
        ),
        SizedBox(height: data.sy(8)),
        TextField(
          controller: controller,
          obscureText: obscureText,
          textAlignVertical: TextAlignVertical.center,
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w400,
            fontSize: data.sp(14).clamp(12.0, 14.0),
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: hintText,
            hintMaxLines: 1,
            hintStyle: TextStyle(
              color: Colors.black.withOpacity(0.6),
              fontWeight: FontWeight.w400,
              fontSize: data.sp(13).clamp(11.0, 13.0),
            ),
            prefixIcon: Icon(
              icon,
              color: Colors.black.withOpacity(0.75),
              size: data.sr(16).clamp(14.0, 16.0),
            ),
            prefixIconConstraints: BoxConstraints(
              minWidth: data.sx(26),
              minHeight: data.sy(16),
            ),
            suffixIcon: suffix,
            suffixIconConstraints: BoxConstraints(
              minWidth: data.sx(24),
              minHeight: data.sy(20),
            ),
            contentPadding: EdgeInsets.only(
              left: data.sx(8),
              right: data.sx(6),
              top: data.sy(2),
              bottom: data.sy(5),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Colors.black.withOpacity(0.35),
              ),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Colors.black.withOpacity(0.45),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EditProfileBottomNav extends StatelessWidget {
  const _EditProfileBottomNav({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.sy(64).clamp(58.0, 68.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(data.sr(16))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _EditProfileNavItem(
            label: 'Home',
            svgAsset: 'assets/images/bottom_nav_home_icon.svg',
            onTap: () => Navigator.of(
              context,
            ).pushReplacementNamed(AppRouter.homeOwnerInterface),
          ),
          _EditProfileNavItem(
            label: 'Estimates',
            svgAsset: 'assets/images/bottom_nav_estimates_icon.svg',
            onTap: () => Navigator.of(
              context,
            ).pushReplacementNamed(AppRouter.homeOwnerEstimates),
          ),
          _EditProfileNavItem(
            label: 'Projects',
            svgAsset: 'assets/images/bottom_nav_projects_icon.svg',
            onTap: () => Navigator.of(
              context,
            ).pushReplacementNamed(AppRouter.homeOwnerProjects),
          ),
          _EditProfileNavItem(
            label: 'Notification',
            svgAsset: 'assets/images/bottom_nav_notification_icon.svg',
            onTap: () => Navigator.of(
              context,
            ).pushReplacementNamed(AppRouter.homeOwnerNotification),
          ),
          _EditProfileNavItem(
            label: 'Profile',
            svgAsset: 'assets/images/bottom_nav_profile_icon.svg',
            active: true,
            onTap: () => Navigator.of(
              context,
            ).pushReplacementNamed(AppRouter.homeOwnerProfile),
          ),
        ],
      ),
    );
  }
}

class _EditProfileNavItem extends StatelessWidget {
  const _EditProfileNavItem({
    required this.label,
    required this.svgAsset,
    this.active = false,
    this.onTap,
  });

  final String label;
  final String svgAsset;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: label == 'Profile'
                ? Icon(
                    active ? Icons.person : Icons.person_outline,
                    size: 20,
                    color: active
                        ? AppColors.primaryGrStart
                        : const Color(0xFF9A9A9A),
                  )
                : label == 'Notification'
                ? Icon(
                    active
                        ? Icons.notifications
                        : Icons.notifications_none_outlined,
                    size: 20,
                    color: active
                        ? AppColors.primaryGrStart
                        : const Color(0xFF9A9A9A),
                  )
                : SvgPicture.asset(
                    svgAsset,
                    fit: BoxFit.contain,
                    colorFilter: ColorFilter.mode(
                      active
                          ? AppColors.primaryGrStart
                          : const Color(0xFF9A9A9A),
                      BlendMode.srcIn,
                    ),
                  ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: active ? AppColors.primaryGrStart : const Color(0xFF9A9A9A),
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

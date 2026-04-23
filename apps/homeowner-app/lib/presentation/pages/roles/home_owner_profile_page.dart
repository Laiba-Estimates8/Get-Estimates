import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/biometric_auth_service.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/auth/synthetic_auth_email.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/presentation/widgets/home_owner_shell_lock_actions.dart';
import 'package:app/presentation/widgets/app_success_feedback.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Resolves once; reads [PackageInfo] from the built app (pubspec/CI `version`+`build-number`).
final Future<PackageInfo> _kAppPackageInfo = PackageInfo.fromPlatform();

class HomeOwnerProfilePage extends StatefulWidget {
  const HomeOwnerProfilePage({super.key});

  @override
  State<HomeOwnerProfilePage> createState() => _HomeOwnerProfilePageState();
}

class _HomeOwnerProfilePageState extends State<HomeOwnerProfilePage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  bool _isQuickSignInEnabled = false;

  @override
  void initState() {
    super.initState();
    _checkQuickSignInState();
  }

  Future<void> _checkQuickSignInState() async {
    final enabled = await BiometricAuthService.instance.hasSetupQuickSignIn();
    if (mounted) setState(() => _isQuickSignInEnabled = enabled);
  }

  void _toggleQuickSignIn() async {
    final authService = BiometricAuthService.instance;
    final canAuth = await authService.canAuthenticate();
    if (!canAuth) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Biometrics are not supported or enrolled on this device.'),
          backgroundColor: Color(0xFFD9534F),
        ),
      );
      return;
    }

    if (_isQuickSignInEnabled) {
      await authService.disableQuickSignIn();
      if (!mounted) return;
      setState(() => _isQuickSignInEnabled = false);
      HomeOwnerShellLockActions.maybeOf(context)?.onQuickSignInDisabled();
      await AppSuccessFeedback.show(
        context,
        'Quick Sign-In disabled.',
      );
    } else {
      // Need password to set it up, but since they're logged in, we don't have it here natively.
      // A full implementation might prompt for password, or since Firebase is logged in, we might just need to store their phone and ask for password once. 
      // For this demo, let's just prompt for password.
      _showPasswordPrompt();
    }
  }

  Future<void> _showPasswordPrompt() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final phone = await resolveTenDigitPhoneForUser(currentUser);
    if (!mounted) return;
    if (phone == null || phone.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Add or verify your phone number on your account, then try again.',
          ),
          backgroundColor: Color(0xFFD9534F),
        ),
      );
      return;
    }

    final password = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const _EnableQuickSignInDialog(),
    );

    if (password == null || !mounted) return;

    final success =
        await BiometricAuthService.instance.setupQuickSignIn(phone, password);
    if (success && mounted) {
      setState(() => _isQuickSignInEnabled = true);
      await AppSuccessFeedback.show(
        context,
        'Quick Sign-In enabled successfully!',
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Biometric verification was cancelled or failed. Try again.',
          ),
          backgroundColor: Color(0xFFD9534F),
        ),
      );
    }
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
      if (r is String &&
          r.isNotEmpty &&
          r != AppRouter.homeOwnerProfile) {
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
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
          ),
        ),
        builder: (context, data) {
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
                  data.homeOwnerShellNavOverlayHeight(context),
                ),
                child: Column(
                  children: [
                    _buildTopBar(context, data),
                    SizedBox(height: data.sy(36)),
                    _buildProfileCard(context, data),
                    SizedBox(height: data.sy(24)),
                    _buildSettingsCard(data),
                    SizedBox(height: data.sy(24)),
                    _buildHelpCard(context, data),
                    SizedBox(height: data.sy(24)),
                    _buildAccountCard(context, data),
                    SizedBox(height: data.sy(60)),
                    FutureBuilder<PackageInfo>(
                      future: _kAppPackageInfo,
                      builder: (context, snap) {
                        final style = TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                          fontWeight: FontWeight.w400,
                        );
                        if (snap.hasData) {
                          final p = snap.data!;
                          return Text(
                            'Get Estimates Beta ${p.version}+${p.buildNumber}',
                            textAlign: TextAlign.center,
                            style: style,
                          );
                        }
                        if (snap.hasError) {
                          return Text(
                            'Get Estimates Beta',
                            textAlign: TextAlign.center,
                            style: style,
                          );
                        }
                        return Text(
                          'Get Estimates Beta',
                          textAlign: TextAlign.center,
                          style: style,
                        );
                      },
                    ),
                    Text(
                      '© 2026 Get Estimates',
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
    return SizedBox(
      height: data.sy(32).clamp(30.0, 36.0),
      child: Row(
        children: [
          InkWell(
            onTap: () => _onProfileBackPressed(context),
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
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'Profile Settings',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(28).clamp(22.0, 28.0),
                    height: 24 / 28,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, ResponsivePageData data) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseAuth.instance.currentUser != null
          ? FirebaseFirestore.instance
              .collection('users')
              .doc(FirebaseAuth.instance.currentUser!.uid)
              .snapshots()
          : null,
      builder: (context, snapshot) {
        String name = 'User';
        String phoneNumber = '+00 000 0000000';
        
        if (snapshot.hasData && snapshot.data!.exists) {
          final userData = snapshot.data!.data() as Map<String, dynamic>?;
          if (userData != null) {
            final fn = userData['fullName'] ??
                userData['name'] ??
                userData['firstName'];
            name = fn?.toString().trim() ?? '';
            phoneNumber = userData['phoneNumber'] ??
                userData['phone'] ??
                FirebaseAuth.instance.currentUser?.phoneNumber ??
                '+00 000 0000000';
          }
        }
        if (name.isEmpty) {
          final dn = FirebaseAuth.instance.currentUser?.displayName?.trim();
          if (dn != null && dn.isNotEmpty) name = dn;
        }
        if (name.isEmpty) name = 'User';
        
        if (phoneNumber == '+00 000 0000000' && FirebaseAuth.instance.currentUser?.phoneNumber != null) {
            phoneNumber = FirebaseAuth.instance.currentUser!.phoneNumber!;
        }

        String initials = '';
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
                            color: Colors.black,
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
                        color: Colors.black,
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
                    color: Colors.black,
                    size: data.sr(16),
                  ),
                  SizedBox(width: data.sx(12)),
                  Text(
                    phoneNumber,
                    style: TextStyle(
                      color: Colors.black,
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

  Widget _buildSettingsCard(ResponsivePageData data) {
    return _glassCard(
      data: data,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(24),
        data.sx(20),
        data.sy(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(data, 'Quick Sign In'),
          SizedBox(height: data.sy(16)),
          _rowItem(
            data: data,
            icon: Icons.fingerprint,
            title: 'Setup Biometric / FaceID',
            subtitle: 'Enable quick sign in',
            onTap: _toggleQuickSignIn,
            trailingWidget: Switch(
              value: _isQuickSignInEnabled,
              onChanged: (_) => _toggleQuickSignIn(),
              activeThumbColor: const Color(0xFF4C8F70),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpCard(BuildContext context, ResponsivePageData data) {
    return _glassCard(
      data: data,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(24),
        data.sx(20),
        data.sy(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(data, 'Help & Support'),
          SizedBox(height: data.sy(16)),
          _rowItem(
            data: data,
            icon: Icons.help_outline,
            title: 'FAQ',
            subtitle: 'Frequently asked questions',
            trailing: Icons.chevron_right,
            onTap: () =>
                Navigator.of(context).pushNamed(AppRouter.homeOwnerHelp),
          ),
          Divider(
            color: Color.fromRGBO(255, 255, 255, 0.7),
            height: data.sy(14),
          ),
          _rowItem(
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

  Widget _buildAccountCard(BuildContext context, ResponsivePageData data) {
    return _glassCard(
      data: data,
      radius: data.sr(18),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _simpleActionRow(
            data: data,
            icon: Icons.logout,
            label: 'Logout',
            labelColor: Colors.black,
            onTap: () async {
              debugPrint('[STARTUP_FLOW] Profile Logout: starting');
              await FirebaseAuth.instance.signOut();
              await LocalStorageService.instance.setIsLoggedIn(false);
              await LocalStorageService.instance.setQuickSignInEnabled(false);
              await BiometricAuthService.instance.disableQuickSignIn();
              if (!context.mounted) return;
              debugPrint(
                '[STARTUP_FLOW] Profile Logout -> '
                'pushNamedAndRemoveUntil(${AppRouter.loginSignupOne})',
              );
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRouter.loginSignupOne,
                (route) => false,
              );
            },
          ),
          _simpleActionRow(
            data: data,
            icon: Icons.delete_outline,
            label: 'Delete Account',
            labelColor: Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _glassCard({
    required ResponsivePageData data,
    required Widget child,
    EdgeInsetsGeometry? padding,
    double? radius,
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Color.fromRGBO(255, 255, 255, 0.85),
        borderRadius: BorderRadius.circular(radius ?? data.sr(25)),
      ),
      child: child,
    );
  }

  Widget _cardTitle(ResponsivePageData data, String title) {
    return Text(
      title,
      style: TextStyle(
        color: Colors.black,
        fontSize: data.sp(16).clamp(14.0, 16.0),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _rowItem({
    required ResponsivePageData data,
    required IconData icon,
    required String title,
    required String subtitle,
    IconData? trailing,
    Widget? trailingWidget,
    VoidCallback? onTap,
  }) {
    return SizedBox(
      height: data.sy(72).clamp(66.0, 74.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(10)),
        child: Row(
          children: [
            Icon(icon, color: Colors.black, size: data.sr(16)),
            SizedBox(width: data.sx(12)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null && trailingWidget == null)
              Icon(trailing, color: Colors.black, size: data.sr(18)),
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
}

/// Quick Sign-In password confirmation — verified via Firebase re-authentication.
class _EnableQuickSignInDialog extends StatefulWidget {
  const _EnableQuickSignInDialog();

  @override
  State<_EnableQuickSignInDialog> createState() =>
      _EnableQuickSignInDialogState();
}

class _EnableQuickSignInDialogState extends State<_EnableQuickSignInDialog> {
  final _controller = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  static const _green = Color(0xFF4C8F70);
  static const _greenDark = Color(0xFF3A7057);
  static const _greenFill = Color(0xFFE8F2EC);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _userNeedsPasswordLink {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return true;
    return !u.providerData.any((p) => p.providerId == 'password');
  }

  InputDecoration _fieldDecoration() {
    return InputDecoration(
      hintText: _userNeedsPasswordLink
          ? 'Password (min. 6 characters)'
          : 'Current password',
      errorText: _error,
      filled: true,
      fillColor: _greenFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: const TextStyle(
        color: Color(0xFF6B7280),
        fontWeight: FontWeight.w400,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _green.withValues(alpha: 0.35)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _green.withValues(alpha: 0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _green, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD9534F)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD9534F), width: 1.5),
      ),
      suffixIcon: IconButton(
        icon: Icon(
          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: const Color(0xFF6B7280),
          size: 22,
        ),
        onPressed: _loading ? null : () => setState(() => _obscure = !_obscure),
      ),
    );
  }

  Future<void> _onEnable() async {
    final pwd = _controller.text.trim();
    if (pwd.isEmpty) {
      setState(() {
        _error = _userNeedsPasswordLink
            ? 'Enter a password (at least 6 characters)'
            : 'Enter your current password';
      });
      return;
    }

    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _error = 'Unable to verify account. Sign in again.');
      return;
    }

    final needsLink = !user.providerData.any((p) => p.providerId == 'password');
    if (needsLink && pwd.length < 6) {
      setState(() => _error = 'Use at least 6 characters for your password.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    var usedReauthenticate = false;
    try {
      await user.reload();
      user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'Unable to verify account. Sign in again.';
        });
        return;
      }

      final hasPassword =
          user.providerData.any((p) => p.providerId == 'password');
      usedReauthenticate = hasPassword;

      late final String emailForCred;
      if (hasPassword) {
        var email = resolveAuthEmailForPasswordProvider(user);
        email ??= await fetchSyntheticEmailFromUserFirestore(user.uid);
        if (email == null || email.isEmpty) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = 'Unable to verify account. Sign in again.';
          });
          return;
        }
        emailForCred = email;
      } else {
        final ten = await resolveTenDigitPhoneForUser(user);
        if (ten == null || ten.length != 10) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error =
                'Could not read your phone number. Verify your phone, then retry.';
          });
          return;
        }
        final syn = syntheticEmailFromTenDigits(ten);
        if (syn.isEmpty) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = 'Invalid phone on file. Update your profile and retry.';
          });
          return;
        }
        emailForCred = syn;
      }

      final cred =
          EmailAuthProvider.credential(email: emailForCred, password: pwd);
      if (hasPassword) {
        await user.reauthenticateWithCredential(cred);
      } else {
        await user.linkWithCredential(cred);
      }
      if (!mounted) return;
      Navigator.of(context).pop(pwd);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
          _error = usedReauthenticate
              ? 'Password does not match your account.'
              : 'Could not add this password. Try a different one.';
        } else if (e.code == 'email-already-in-use' ||
            e.code == 'credential-already-in-use') {
          _error =
              'This phone may already have a password account. Sign in with phone and password, or contact support.';
        } else if (e.code == 'weak-password') {
          _error = 'Password is too weak. Use at least 6 characters.';
        } else if (e.code == 'too-many-requests') {
          _error = 'Too many attempts. Try again later.';
        } else if (e.code == 'requires-recent-login') {
          _error = 'Please sign out and sign in again, then retry.';
        } else {
          _error = 'Could not verify. Try again.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Something went wrong. Check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  icon: const Icon(Icons.close_rounded, color: Color(0xFF6B7280)),
                  tooltip: 'Close',
                  onPressed: _loading ? null : () => Navigator.of(context).pop(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    SizedBox(
                      height: 56,
                      child: Image.asset(
                        'assets/images/ls_page_3_logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [_green, _greenDark],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.fingerprint_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Enable Quick Sign-In',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _userNeedsPasswordLink
                          ? 'You signed in with Google or Apple (or phone without a password). Choose a password (at least 6 characters) for your phone number — it is used with Quick Sign-In and does not change your Google or Apple sign-in.'
                          : 'Enter the password you use to sign in with your phone number. It must match your account before you can use fingerprint or face to sign in.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _controller,
                      obscureText: _obscure,
                      enabled: !_loading,
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _onEnable(),
                      decoration: _fieldDecoration(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              _green.withValues(alpha: 0.55),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _loading ? null : _onEnable,
                        child: _loading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Enable',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

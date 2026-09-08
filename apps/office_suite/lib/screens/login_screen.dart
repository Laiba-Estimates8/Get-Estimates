import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:office_suite/features/password_reset/presentation/password_reset_dialog.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';
import 'package:office_suite/widgets/app_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  static const _workEmailDomain = kWorkEmailDomain;

  final _formKey = GlobalKey<FormState>();
  final _employeeIdController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  bool _obscurePassword = true;

  // Entry animation
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: AppDuration.slow);
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween(
      begin: const Offset(0.04, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
    _employeeIdController.addListener(_onEmployeeIdChanged);
  }

  void _onEmployeeIdChanged() => setState(() {});

  bool get _showsGetEstimatesSuffix {
    final t = _employeeIdController.text.trim();
    if (t.contains('@')) return false;
    return !looksLikeEmployeeId(t);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _employeeIdController.removeListener(_onEmployeeIdChanged);
    _employeeIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Email sent to Firebase — includes [@getestimates.pk] when only local part typed.
  String get _loginEmail =>
      normalizeOfficeLoginEmail(_employeeIdController.text);

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _loginEmail;
    if (email.isEmpty &&
        !looksLikeEmployeeId(_employeeIdController.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter your work email (e.g. jane or jane@getestimates.pk)',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      await _authService.signInWithEmployeeId(
        employeeId: _employeeIdController.text.trim(),
        password: _passwordController.text,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(e.toString())),
              ],
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _togglePasswordVisibility() {
    setState(() => _obscurePassword = !_obscurePassword);
  }

  @override
  Widget build(BuildContext context) {
    final tier = AppBreakpoints.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: switch (tier) {
          ScreenTier.expanded => _WideLayout(this),
          ScreenTier.medium => _MediumLayout(this),
          ScreenTier.compact => _NarrowLayout(this),
        },
      ),
    );
  }
}

// ── Wide layout: left brand panel + right form ────────────────────────────────

class _WideLayout extends StatelessWidget {
  const _WideLayout(this.s);
  final _LoginScreenState s;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Left brand panel
        Expanded(flex: 5, child: _BrandPanel()),
        // Right form panel
        Expanded(
          flex: 4,
          child: FadeTransition(
            opacity: s._fadeAnim,
            child: SlideTransition(
              position: s._slideAnim,
              child: _FormPanel(s),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Narrow layout: just form ───────────────────────────────────────────────────

class _NarrowLayout extends StatelessWidget {
  const _NarrowLayout(this.s);
  final _LoginScreenState s;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: s._fadeAnim,
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Compact brand header
            _AnimatedBrandHeader(
              padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
              minHeight: 220,
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.32),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(child: AppLogo(size: 44)),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Office Suite',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Manage your business in one place',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            _FormPanel(s),
          ],
        ),
      ),
    );
  }
}

// ── Brand panel ───────────────────────────────────────────────────────────────

class _BrandPanel extends StatefulWidget {
  @override
  State<_BrandPanel> createState() => _BrandPanelState();
}

class _BrandPanelState extends State<_BrandPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bgAnim;

  @override
  void initState() {
    super.initState();
    _bgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bgAnim,
      builder: (context, _) {
        final t = _bgAnim.value;
        final primaryMid =
            Color.lerp(
              AppColors.primary,
              AppColors.primaryHover,
              0.25 + (0.2 * t),
            ) ??
            AppColors.primary;
        final primaryDeep =
            Color.lerp(
              AppColors.primary,
              const Color(0xFF0F2F24),
              0.35 + (0.1 * t),
            ) ??
            AppColors.primary;

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryDeep, primaryMid, AppColors.primary],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            children: [
              // Animated abstract circles
              Positioned(
                top: -60 + (8 * math.sin(t * math.pi * 2)),
                right: -60 + (10 * math.cos(t * math.pi * 2)),
                child: _DecorCircle(size: 280, opacity: 0.06),
              ),
              Positioned(
                bottom: -80 + (10 * math.cos(t * math.pi * 2)),
                left: -40 + (8 * math.sin(t * math.pi * 2)),
                child: _DecorCircle(size: 320, opacity: 0.05),
              ),
              Positioned(
                top: MediaQuery.of(context).size.height * (0.33 + (0.02 * t)),
                left: -30 + (6 * math.cos(t * math.pi * 2)),
                child: _DecorCircle(size: 160, opacity: 0.08),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 48,
                  vertical: 48,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Logo
                    FadeSlideIn(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.32),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(child: AppLogo(size: 34)),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Office Suite',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Main heading
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 100),
                      child: const Text(
                        'Manage your\nbusiness from\none place.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 180),
                      child: Text(
                        'A complete Office Suite for leads, sales, quality\ncontrol, and field operations.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 15,
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Feature list
                    ...List.generate(
                      _kFeatures.length,
                      (i) => FadeSlideIn(
                        delay: Duration(milliseconds: 260 + i * 60),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _kFeatures[i],
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Footer
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 500),
                      child: Text(
                        '© 2026 Office Suite. All rights reserved.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Medium layout: compact brand strip + centered form ───────────────────────

class _MediumLayout extends StatelessWidget {
  const _MediumLayout(this.s);
  final _LoginScreenState s;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: s._fadeAnim,
      child: Column(
        children: [
          _AnimatedBrandHeader(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            minHeight: 100,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(child: AppLogo(size: 30)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Office Suite',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Manage your business in one place',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Sign in',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SlideTransition(
              position: s._slideAnim,
              child: _FormPanel(s),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedBrandHeader extends StatefulWidget {
  const _AnimatedBrandHeader({
    required this.child,
    required this.padding,
    required this.minHeight,
  });

  final Widget child;
  final EdgeInsets padding;
  final double minHeight;

  @override
  State<_AnimatedBrandHeader> createState() => _AnimatedBrandHeaderState();
}

class _AnimatedBrandHeaderState extends State<_AnimatedBrandHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bgAnim;

  @override
  void initState() {
    super.initState();
    _bgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bgAnim,
      builder: (context, _) {
        final t = _bgAnim.value;
        final primaryMid =
            Color.lerp(
              AppColors.primary,
              AppColors.primaryHover,
              0.25 + (0.2 * t),
            ) ??
            AppColors.primary;
        final primaryDeep =
            Color.lerp(
              AppColors.primary,
              const Color(0xFF0F2F24),
              0.35 + (0.1 * t),
            ) ??
            AppColors.primary;

        return Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: widget.minHeight),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryDeep, primaryMid, AppColors.primary],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -70 + (8 * math.sin(t * math.pi * 2)),
                right: -65 + (9 * math.cos(t * math.pi * 2)),
                child: const _DecorCircle(size: 220, opacity: 0.08),
              ),
              Positioned(
                bottom: -85 + (9 * math.cos(t * math.pi * 2)),
                left: -45 + (7 * math.sin(t * math.pi * 2)),
                child: const _DecorCircle(size: 240, opacity: 0.06),
              ),
              Positioned(
                top: 8 + (6 * math.sin(t * math.pi * 2)),
                left: -30 + (6 * math.cos(t * math.pi * 2)),
                child: const _DecorCircle(size: 120, opacity: 0.09),
              ),
              Padding(padding: widget.padding, child: widget.child),
            ],
          ),
        );
      },
    );
  }
}

const _kFeatures = [
  'Role-based access for all departments',
  'Real-time leads & task tracking',
  'Field visits with geo-location',
  'Fabricator KYC & vetting pipeline',
  'Customer support & live chat',
];

class _DecorCircle extends StatelessWidget {
  const _DecorCircle({required this.size, required this.opacity});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: opacity),
          width: 1.5,
        ),
      ),
    );
  }
}

// ── Form panel ────────────────────────────────────────────────────────────────

class _FormPanel extends StatelessWidget {
  const _FormPanel(this.s);
  final _LoginScreenState s;

  @override
  Widget build(BuildContext context) {
    final tier = AppBreakpoints.of(context);
    final isWide = tier == ScreenTier.expanded;
    final horizontal = switch (tier) {
      ScreenTier.compact => 16.0,
      ScreenTier.medium => 28.0,
      ScreenTier.expanded => 52.0,
    };
    final vertical = switch (tier) {
      ScreenTier.compact => 20.0,
      ScreenTier.medium => 28.0,
      ScreenTier.expanded => 48.0,
    };
    final maxFormWidth = switch (tier) {
      ScreenTier.compact => 420.0,
      ScreenTier.medium => 500.0,
      ScreenTier.expanded => 380.0,
    };

    return Container(
      color: AppColors.surface,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontal,
            vertical: vertical,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxFormWidth),
            child: Form(
              key: s._formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Heading
                  const Text('Welcome back', style: AppText.h1),
                  const SizedBox(height: 6),
                  const Text(
                    'Sign in with your work email from HR',
                    style: AppText.bodySmall,
                  ),
                  SizedBox(height: isWide ? 36 : 28),

                  _FieldLabel('WORK EMAIL'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: s._employeeIdController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    style: AppText.mono,
                    decoration: InputDecoration(
                      hintText: s._showsGetEstimatesSuffix
                          ? 'jane'
                          : 'jane@getestimates.pk',
                      prefixIcon: const Icon(Icons.person_outline, size: 18),
                      suffixText: s._showsGetEstimatesSuffix
                          ? _LoginScreenState._workEmailDomain
                          : null,
                      suffixStyle: AppText.mono.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      hintStyle: AppText.mono.copyWith(
                        color: AppColors.textHint,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (value.isEmpty) {
                        return 'Work email is required';
                      }
                      if (value.length < 2) {
                        return 'Value is too short';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Password field
                  _FieldLabel('PASSWORD'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: s._passwordController,
                    obscureText: s._obscurePassword,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      prefixIcon: const Icon(Icons.lock_outline, size: 18),
                      suffixIcon: IconButton(
                        icon: Icon(
                          s._obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 18,
                        ),
                        onPressed: s._togglePasswordVisibility,
                      ),
                    ),
                    onFieldSubmitted: (_) => s._handleLogin(),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Password is required';
                      }
                      if (v.length < 4) {
                        return 'Minimum 4 characters';
                      }
                      return null;
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: s._isLoading ? null : () => showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => const PasswordResetDialog(),
                      ),
                      child: const Text('Forgot password?'),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Sign In button
                  _SignInButton(isLoading: s._isLoading, onTap: s._handleLogin),
                  const SizedBox(height: 28),

                  // Info note
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.warningSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.warning,
                          size: 15,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Use the same work email shown in the employee list '
                            '(e.g. jane or jane@getestimates.pk). Default password '
                            'is 123456 unless HR set another. If you see '
                            '"too many attempts", wait 15 minutes and try again.',
                            style: AppText.bodySmall.copyWith(
                              color: AppColors.warning,
                              height: 1.5,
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
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppText.label);
  }
}

class _SignInButton extends StatefulWidget {
  const _SignInButton({required this.isLoading, required this.onTap});
  final bool isLoading;
  final VoidCallback onTap;

  @override
  State<_SignInButton> createState() => _SignInButtonState();
}

class _SignInButtonState extends State<_SignInButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: widget.isLoading
          ? SystemMouseCursors.wait
          : SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.isLoading ? null : widget.onTap,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          height: 48,
          decoration: BoxDecoration(
            color: widget.isLoading
                ? AppColors.primary.withValues(alpha: 0.7)
                : (_hovered ? AppColors.primaryHover : AppColors.primary),
            borderRadius: BorderRadius.circular(12),
            boxShadow: _hovered && !widget.isLoading
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: widget.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Sign In',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

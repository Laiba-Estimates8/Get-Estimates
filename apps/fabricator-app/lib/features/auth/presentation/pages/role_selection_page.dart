import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RoleSelectionPage extends StatefulWidget {
  const RoleSelectionPage({super.key});

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage>
    with SingleTickerProviderStateMixin {
  AuthUserRole? _selectingRole;
  late final AnimationController _introController;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _continueLockedRole());
  }

  Future<void> _continueLockedRole() async {
    final savedRole = LocalStorageService.instance.selectedAuthRole;
    if (savedRole != 'architect' && savedRole != 'fabricator') return;
    if (!mounted) return;
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      final route = await getIt<AuthRouteRepository>().routeForCurrentUser();
      if (!mounted) return;
      context.go(route);
      return;
    }
    // A device role is deliberately immutable after the first choice. The
    // account flow can continue, but the role chooser cannot be reopened.
    context.goNamed(AppRouter.architectSignIn);
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  Future<void> _selectRole(BuildContext context, AuthUserRole role) async {
    if (_selectingRole != null) return;
    setState(() => _selectingRole = role);
    try {
      final currentDraft = getIt<LoadAuthSignUpDraftUseCase>()();
      final nextDraft = currentDraft.copyWith(role: role);
      await getIt<SaveAuthSignUpDraftUseCase>()(nextDraft);
      await LocalStorageService.instance.setSelectedAuthRole(role.name);
      if (role == AuthUserRole.architect) {
        if (!context.mounted) return;
        // Match the fabricator flow: OTP creates the real Firebase Auth UID;
        // the architect KYC form then writes against that same UID.
        context.goNamed(AppRouter.loginSignupOne);
        return;
      }
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .set({
              'selectedRole': role.name,
              'selectedRoleAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      }
      if (!context.mounted) return;
      context.goNamed(AppRouter.loginSignupOne);
    } catch (error) {
      if (!context.mounted) return;
      setState(() => _selectingRole = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select ${role.name}: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFFF4F7F5),
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: ResponsivePage(
        designWidth: 375,
        designHeight: 812,
        statusBarForegroundColor: Colors.white,
        decoration: const BoxDecoration(color: Color(0xFFF4F7F5)),
        builder: (context, data) => AnimatedBuilder(
          animation: _introController,
          builder: (context, _) => LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 700;
              final horizontal = constraints.maxWidth >= 600 ? 40.0 : 20.0;
              return Stack(
                children: [
                  _RoleSelectionBackdrop(height: compact ? 260 : 300),
                  SafeArea(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        horizontal,
                        compact ? 18 : 26,
                        horizontal,
                        28,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Opacity(
                                opacity: _introOpacity(0.04, 0.24),
                                child: const _BrandMark(),
                              ),
                              SizedBox(height: compact ? 28 : 42),
                              Opacity(
                                opacity: _introOpacity(0.12, 0.38),
                                child: Transform.translate(
                                  offset: Offset(
                                    0,
                                    14 * (1 - _introProgress(0.12, 0.38)),
                                  ),
                                  child: const Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Choose your\nworkspace',
                                        style: TextStyle(
                                          fontFamily: 'AloeveraSans',
                                          color: Colors.white,
                                          fontSize: 36,
                                          height: 1.02,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -1.1,
                                        ),
                                      ),
                                      SizedBox(height: 12),
                                      Text(
                                        'We’ll tailor the tools and dashboard to your work.',
                                        style: TextStyle(
                                          color: Color(0xFFD9E8E0),
                                          fontSize: 14,
                                          height: 1.4,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 30 : 38),
                              Opacity(
                                opacity: _introOpacity(0.34, 0.62),
                                child: Transform.translate(
                                  offset: Offset(
                                    0,
                                    22 * (1 - _introProgress(0.34, 0.62)),
                                  ),
                                  child: Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.all(compact ? 16 : 18),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(28),
                                      border: Border.all(
                                        color: const Color(0xFFE4ECE8),
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x1F183A2D),
                                          blurRadius: 36,
                                          offset: Offset(0, 16),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.fromLTRB(
                                            4,
                                            2,
                                            4,
                                            14,
                                          ),
                                          child: Text(
                                            'How do you work?',
                                            style: TextStyle(
                                              color: Color(0xFF1B2B24),
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        _InteractiveRoleCard(
                                          imageAsset:
                                              'assets/images/role_fabricator_3d.png',
                                          eyebrow: 'BUILD & INSTALL',
                                          title: 'Fabricator',
                                          description:
                                              'Find projects, prepare estimates and manage fabrication work.',
                                          isSelecting:
                                              _selectingRole ==
                                              AuthUserRole.fabricator,
                                          onTap: () => _selectRole(
                                            context,
                                            AuthUserRole.fabricator,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        _InteractiveRoleCard(
                                          imageAsset:
                                              'assets/images/role_architect_3d.png',
                                          eyebrow: 'DESIGN & MANAGE',
                                          title: 'Architect',
                                          description:
                                              'Publish designs, present your work and manage projects.',
                                          isSelecting:
                                              _selectingRole ==
                                              AuthUserRole.architect,
                                          onTap: () => _selectRole(
                                            context,
                                            AuthUserRole.architect,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Opacity(
                                opacity: _introOpacity(0.62, 0.9),
                                child: const Center(
                                  child: Text(
                                    'Select the role that matches your professional work.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Color(0xFF718078),
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  double _introProgress(double begin, double end) {
    final value = ((_introController.value - begin) / (end - begin)).clamp(
      0.0,
      1.0,
    );
    return Curves.easeOutCubic.transform(value);
  }

  double _introOpacity(double begin, double end) =>
      _introProgress(begin, end).clamp(0.0, 1.0);
}

class _RoleSelectionBackdrop extends StatelessWidget {
  const _RoleSelectionBackdrop({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        width: double.infinity,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF244F3E), Color(0xFF39785D)],
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(42),
            bottomRight: Radius.circular(42),
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -52,
              top: -60,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x1FFFFFFF), width: 28),
                ),
              ),
            ),
            Positioned(
              right: 54,
              bottom: 32,
              child: Transform.rotate(
                angle: -0.3,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    color: const Color(0x0FFFFFFF),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.architecture_rounded, color: Colors.white, size: 17),
          SizedBox(width: 7),
          Text(
            'GET ESTIMATES',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _InteractiveRoleCard extends StatefulWidget {
  const _InteractiveRoleCard({
    required this.imageAsset,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.isSelecting,
    required this.onTap,
  });

  final String imageAsset;
  final String eyebrow;
  final String title;
  final String description;
  final bool isSelecting;
  final VoidCallback onTap;

  @override
  State<_InteractiveRoleCard> createState() => _InteractiveRoleCardState();
}

class _InteractiveRoleCardState extends State<_InteractiveRoleCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.isSelecting ? null : widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          borderRadius: radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.isSelecting
                  ? const Color(0xFFEDF7F1)
                  : const Color(0xFFF7F9F8),
              borderRadius: radius,
              border: Border.all(
                color: widget.isSelecting
                    ? AppColors.primaryGrEnd
                    : const Color(0xFFE3EAE6),
                width: widget.isSelecting ? 1.4 : 1,
              ),
              boxShadow: widget.isSelecting
                  ? const [
                      BoxShadow(
                        color: Color(0x243F7F62),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 74,
                  height: 88,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFE8F4ED), Color(0xFFD4E9DD)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Image.asset(widget.imageAsset, fit: BoxFit.contain),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.eyebrow,
                        style: const TextStyle(
                          color: AppColors.primaryGrEnd,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.title,
                        style: const TextStyle(
                          color: Color(0xFF13231C),
                          fontFamily: 'AloeveraSans',
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.description,
                        style: const TextStyle(
                          color: Color(0xFF68776F),
                          fontSize: 11.5,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: widget.isSelecting
                      ? const SizedBox(
                          key: ValueKey('loading'),
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Color(0xFF3F8062),
                          ),
                        )
                      : const SizedBox(
                          key: ValueKey('arrow'),
                          width: 30,
                          height: 30,
                          child: Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: AppColors.primaryGrEnd,
                            size: 16,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

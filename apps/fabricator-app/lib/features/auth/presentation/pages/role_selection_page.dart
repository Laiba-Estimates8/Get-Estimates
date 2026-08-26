import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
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
        systemNavigationBarColor: Color(0xFF173F32),
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: ResponsivePage(
        designWidth: 375,
        designHeight: 812,
        statusBarForegroundColor: Colors.white,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF174C3C), Color(0xFF8FC79A), Color(0xFF163F32)],
            stops: [0, 0.54, 1],
          ),
        ),
        builder: (context, data) => AnimatedBuilder(
          animation: _introController,
          builder: (context, _) => LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 720;
              final horizontal = constraints.maxWidth >= 600 ? 44.0 : 24.0;
              final topGap = compact ? 150.0 : 228.0;
              return SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Column(
                        children: [
                          SizedBox(height: topGap),
                          Opacity(
                            opacity: _introOpacity(0.08, 0.36),
                            child: Transform.translate(
                              offset: Offset(
                                0,
                                14 * (1 - _introProgress(0.08, 0.36)),
                              ),
                              child: const Column(
                                children: [
                                  Text(
                                    'Choose Your Role',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'AloeveraSans',
                                      color: Colors.white,
                                      fontSize: 25,
                                      height: 1.1,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 14),
                                  Text(
                                    'Select what describes you best',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Color(0xFFE6EFEA),
                                      fontSize: 17,
                                      height: 1.2,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 34 : 56),
                          Opacity(
                            opacity: _introOpacity(0.3, 0.66),
                            child: Transform.translate(
                              offset: Offset(
                                0,
                                18 * (1 - _introProgress(0.3, 0.66)),
                              ),
                              child: Column(
                                children: [
                                  _InteractiveRoleCard(
                                    icon: Icons.engineering_outlined,
                                    title: 'Fabricator',
                                    description:
                                        'I provide window installation services',
                                    isSelecting:
                                        _selectingRole ==
                                        AuthUserRole.fabricator,
                                    onTap: () => _selectRole(
                                      context,
                                      AuthUserRole.fabricator,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _InteractiveRoleCard(
                                    icon: Icons.architecture_outlined,
                                    title: 'Designer',
                                    description:
                                        'I design and manage construction projects',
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
                        ],
                      ),
                    ),
                  ),
                ),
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

class _InteractiveRoleCard extends StatefulWidget {
  const _InteractiveRoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.isSelecting,
    required this.onTap,
  });

  final IconData icon;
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
    final radius = BorderRadius.circular(8);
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
            constraints: const BoxConstraints(minHeight: 82),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: widget.isSelecting
                  ? const Color(0xFFF0F7F3)
                  : const Color(0xFFF9FAF9),
              borderRadius: radius,
              border: Border.all(
                color: widget.isSelecting
                    ? const Color(0xFF3E8C6B)
                    : const Color(0xFFE3E8E5),
                width: widget.isSelecting ? 1.3 : 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14122920),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 42,
                  child: Icon(
                    widget.icon,
                    size: 31,
                    color: const Color(0xFF586276),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          color: Color(0xFF111613),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.description,
                        style: const TextStyle(
                          color: Color(0xFF737873),
                          fontSize: 13,
                          height: 1.25,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (widget.isSelecting) ...[
                  const SizedBox(width: 10),
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Color(0xFF3E8C6B),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

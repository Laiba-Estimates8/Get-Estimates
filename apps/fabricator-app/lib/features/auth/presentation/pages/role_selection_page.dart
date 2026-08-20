import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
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
        await FirebaseFirestore.instance.collection('users').doc(
          currentUser.uid,
        ).set({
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
        systemNavigationBarColor: Color(0xFF17382D),
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: ResponsivePage(
        designWidth: 375,
        designHeight: 812,
        statusBarForegroundColor: Colors.white,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
          ),
        ),
        builder: (context, data) => AnimatedBuilder(
          animation: _introController,
          builder: (context, _) => Stack(
            children: [
              Positioned(
                top: data.sy(-28),
                left: data.sx(-190),
                child: SizedBox(
                  width: data.sx(649),
                  height: data.sy(840),
                  child: IgnorePointer(
                    child: Image.asset(
                      'assets/images/onboarding_page_2_bg_effect.png',
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxHeight < 700;
                    final horizontal = constraints.maxWidth >= 600
                        ? 48.0
                        : 24.0;
                    return Stack(
                      children: [
                        SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            compact ? 46 : 112,
                            horizontal,
                            88,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: Column(
                              children: [
                                Text(
                                  _revealedText(
                                    'Choose Your Role',
                                    _introController.value,
                                  ),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'AloeveraSans',
                                    color: Colors.white,
                                    fontSize: compact ? 28 : 30,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Opacity(
                                  opacity: _introOpacity(0.38, 0.68),
                                  child: Transform.translate(
                                    offset: Offset(
                                      0,
                                      10 * (1 - _introProgress(0.38, 0.68)),
                                    ),
                                    child: Text(
                                      'Select what describes you best',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.88,
                                        ),
                                        fontSize: compact ? 17 : 19,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: compact ? 34 : 52),
                                _RoleCard(
                                  imageAsset:
                                      'assets/images/role_fabricator_3d.png',
                                  title: 'Fabricator',
                                  description:
                                      'I provide window installation services',
                                  isSelecting:
                                      _selectingRole == AuthUserRole.fabricator,
                                  entranceProgress: _introProgress(0.48, 0.78),
                                  onTap: () => _selectRole(
                                    context,
                                    AuthUserRole.fabricator,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _RoleCard(
                                  imageAsset:
                                      'assets/images/role_architect_3d.png',
                                  title: 'Architect',
                                  description: 'I manage construction projects',
                                  isSelecting:
                                      _selectingRole == AuthUserRole.architect,
                                  entranceProgress: _introProgress(0.62, 0.92),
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
                    );
                  },
                ),
              ),
            ],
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

  String _revealedText(String value, double progress) {
    final count = (Curves.easeOut.transform(progress) * value.length)
        .round()
        .clamp(0, value.length);
    return value.substring(0, count);
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.imageAsset,
    required this.title,
    required this.description,
    required this.isSelecting,
    required this.entranceProgress,
    required this.onTap,
  });

  final String imageAsset;
  final String title;
  final String description;
  final bool isSelecting;
  final double entranceProgress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: entranceProgress,
      child: Transform.translate(
        offset: Offset(0, 26 * (1 - entranceProgress)),
        child: _InteractiveRoleCard(
          imageAsset: imageAsset,
          title: title,
          description: description,
          isSelecting: isSelecting,
          onTap: onTap,
        ),
      ),
    );
  }
}

class _InteractiveRoleCard extends StatefulWidget {
  const _InteractiveRoleCard({
    required this.imageAsset,
    required this.title,
    required this.description,
    required this.isSelecting,
    required this.onTap,
  });

  final String imageAsset;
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
    final radius = BorderRadius.circular(18);
    return AnimatedScale(
      scale: _pressed ? 0.975 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          borderRadius: radius,
          child: Ink(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.97),
              borderRadius: radius,
              border: Border.all(color: Colors.white.withValues(alpha: 0.75)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330E2A20),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
                BoxShadow(
                  color: Color(0x1AFFFFFF),
                  blurRadius: 2,
                  offset: Offset(0, -1),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF4EF),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFD4E9DE)),
                  ),
                  child: Image.asset(widget.imageAsset, fit: BoxFit.contain),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          color: Color(0xFF13231C),
                          fontFamily: 'AloeveraSans',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.description,
                        style: const TextStyle(
                          color: Color(0xFF68776F),
                          fontSize: 13.5,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: widget.isSelecting
                      ? const SizedBox(
                          key: ValueKey('loading'),
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Color(0xFF3F8062),
                          ),
                        )
                      : Container(
                          key: const ValueKey('arrow'),
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: Color(0xFF3F8062),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 18,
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

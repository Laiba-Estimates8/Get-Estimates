import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class RoleSelectionPage extends StatelessWidget {
  const RoleSelectionPage({super.key});

  Future<void> _selectRole(BuildContext context, AuthUserRole role) async {
    final currentDraft = getIt<LoadAuthSignUpDraftUseCase>()();
    await getIt<SaveAuthSignUpDraftUseCase>()(
      currentDraft.copyWith(role: role),
    );
    if (!context.mounted) return;
    if (role == AuthUserRole.architect) {
      context.goNamed(AppRouter.architectWorkspace);
    } else {
      context.goNamed(AppRouter.loginSignupOne);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final background = AppColors.pageBackground(context);
    final text = AppColors.textFor(context);
    final muted = AppColors.mutedFor(context);

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth >= 700 ? 64.0 : 24.0;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, 28, horizontal, 36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BrandMark(isDark: isDark),
                    const SizedBox(height: 44),
                    Text(
                      'Choose your role',
                      style: TextStyle(
                        color: text,
                        fontSize: 34,
                        height: 1.08,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Set up the right workspace for the way you work with Get Estimates.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 16,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 32),
                    _RoleCard(
                      icon: Icons.handyman_outlined,
                      eyebrow: 'BUILD & PRICE',
                      title: 'I am a fabricator',
                      description:
                          'Create accurate estimates, manage projects, and connect with homeowners.',
                      accent: AppColors.primaryGrStart,
                      onTap: () =>
                          _selectRole(context, AuthUserRole.fabricator),
                    ),
                    const SizedBox(height: 16),
                    _RoleCard(
                      icon: Icons.architecture_outlined,
                      eyebrow: 'DESIGN & INSPIRE',
                      title: 'I am an architect',
                      description:
                          'Showcase your work, share design expertise, and collaborate on beautiful spaces.',
                      accent: const Color(0xFF8B6B4A),
                      onTap: () => _selectRole(context, AuthUserRole.architect),
                    ),
                    const SizedBox(height: 28),
                    Center(
                      child: TextButton(
                        onPressed: () =>
                            context.goNamed(AppRouter.loginSignupSixSignIn),
                        child: Text(
                          'Already have an account? Sign in',
                          style: TextStyle(
                            color: AppColors.primaryGrStart,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGrGradient,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.grid_view_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Text(
          'GET ESTIMATES',
          style: TextStyle(
            color: isDark ? AppColors.darkText : AppColors.text,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.7,
          ),
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surfaceFor(context),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.borderFor(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.06),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: accent, size: 29),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.textFor(context),
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      description,
                      style: TextStyle(
                        color: AppColors.mutedFor(context),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Icon(Icons.arrow_forward_rounded, color: accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

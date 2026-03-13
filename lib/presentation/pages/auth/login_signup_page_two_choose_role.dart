import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class LoginSignupPageTwoChooseRole extends StatelessWidget {
  const LoginSignupPageTwoChooseRole({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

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
        final headerTop = data.sy(227).clamp(data.sy(150), data.sy(260));
        final headerGap = data.sy(8).clamp(3.0, 8.0);
        final cardsHeight = data.sy(248).clamp(204.0, 248.0);
        final titleSize = data.sy(36).clamp(15.0, 27.0);
        final subtitleSize = data.sy(20).clamp(10.5, 14.0);
        final headerEstimatedHeight =
            (titleSize * 1.2) + headerGap + (subtitleSize * 1.25);
        final minCardsTop =
            headerTop + headerEstimatedHeight + data.sy(24).clamp(14.0, 24.0);
        final maxCardsTop =
            data.height - data.topOffset - data.bottomOffset - cardsHeight;
        final cardsTop = maxCardsTop >= minCardsTop
            ? data.sy(337).clamp(minCardsTop, maxCardsTop)
            : math.max(maxCardsTop, data.sy(220));
        final cardGap = data.sy(16).clamp(10.0, 16.0);
        final cardHeight = ((cardsHeight - (2 * cardGap)) / 3).clamp(
          56.0,
          72.0,
        );

        return Stack(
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
            Positioned(
              top: headerTop,
              left: data.sx(33),
              child: SizedBox(
                width: data.sx(311),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Choose Your Role',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: titleSize,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: headerGap),
                    Text(
                      'Select what describes you best',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: subtitleSize,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: cardsTop,
              left: data.sx(21),
              child: SizedBox(
                width: data.sx(335),
                height: cardsHeight,
                child: Column(
                  children: [
                    _RoleCard(
                      data: data,
                      height: cardHeight,
                      title: 'Home Owner',
                      subtitle: 'I need window estimates for my home',
                      icon: Icons.person_rounded,
                      iconColor: Colors.white,
                      isPrimary: true,
                      onTap: () {
                        SignUpFlow.instance.setRole(UserRole.homeOwner);
                        Navigator.of(
                          context,
                        ).pushReplacementNamed(AppRouter.homeOwnerInterface);
                      },
                    ),
                    SizedBox(height: cardGap),
                    _RoleCard(
                      data: data,
                      height: cardHeight,
                      title: 'Fabricator',
                      subtitle: 'I provide window installation services',
                      icon: Icons.construction_outlined,
                      iconColor: const Color(0xFF2F7C5C),
                      onTap: () {
                        SignUpFlow.instance.setRole(UserRole.fabricator);
                        Navigator.of(context).pushReplacementNamed(
                          AppRouter.loginSignupThreeSignUpForm,
                        );
                      },
                    ),
                    SizedBox(height: cardGap),
                    _RoleCard(
                      data: data,
                      height: cardHeight,
                      title: 'Architect',
                      subtitle: 'I manage construction projects',
                      icon: Icons.architecture_outlined,
                      iconColor: const Color(0xFF2F7C5C),
                      onTap: () {
                        SignUpFlow.instance.setRole(UserRole.architect);
                        Navigator.of(context).pushReplacementNamed(
                          AppRouter.loginSignupThreeSignUpForm,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.data,
    required this.height,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.onTap,
    this.isPrimary = false,
  });

  final ResponsivePageData data;
  final double height;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Material(
        color: isPrimary ? Colors.transparent : const Color(0xFFF0F5F3),
        borderRadius: BorderRadius.circular(data.sy(8)),
        child: InkWell(
          borderRadius: BorderRadius.circular(data.sy(8)),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              gradient: isPrimary ? AppColors.primaryGrGradient : null,
              borderRadius: BorderRadius.circular(data.sy(8)),
              border: Border.all(
                color: isPrimary ? Colors.transparent : const Color(0xFFECEBF0),
              ),
            ),
            padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
            child: Row(
              children: [
                Icon(icon, size: data.sy(25), color: iconColor),
                SizedBox(width: data.sx(12)),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: data.sy(16).clamp(13.0, 16.0),
                          color: isPrimary ? Colors.white : const Color(0xFF111111),
                        ),
                      ),
                      SizedBox(height: data.sy(3)),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontWeight: FontWeight.w400,
                          fontSize: data.sy(13).clamp(10.0, 13.0),
                          color: isPrimary
                              ? Colors.white.withValues(alpha: 0.92)
                              : const Color(0xFF707070),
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
    );
  }
}

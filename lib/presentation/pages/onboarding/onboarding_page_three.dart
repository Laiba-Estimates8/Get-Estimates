import 'package:flutter/material.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/l10n/app_localizations.dart';

class OnboardingPageThree extends StatelessWidget {
  const OnboardingPageThree({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final l10n = AppLocalizations.of(context);
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final scaleX = width / _designWidth;
        final scaleY = height / _designHeight;
        final safePadding = MediaQuery.viewPaddingOf(context);

        double sx(double value) => value * scaleX;
        double sy(double value) => value * scaleY;
        final topOffset = (safePadding.top - sy(44)).clamp(0.0, 24.0);
        final bottomOffset = safePadding.bottom.clamp(0.0, 20.0);

        return Scaffold(
          body: Container(
            width: width,
            height: height,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.only(top: topOffset, bottom: bottomOffset),
              child: Stack(
                children: [
                  Positioned(
                    top: sy(-28),
                    left: sx(-190),
                    child: SizedBox(
                      width: sx(649),
                      height: sy(840),
                      child: IgnorePointer(
                        child: Image.asset(
                          'assets/images/onboarding_page_2_bg_effect.png',
                          fit: BoxFit.fill,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: sy(106),
                    left: sx(59),
                    child: SizedBox(
                      width: sx(257),
                      height: sy(334),
                      child: Image.asset(
                        'assets/images/onboarding_page_3_hero.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  Positioned(
                    top: sy(54),
                    left: sx(282),
                    child: SizedBox(
                      width: sx(60),
                      height: sy(32),
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(
                            context,
                          ).pushReplacementNamed(AppRouter.onboardingTwo);
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          foregroundColor: Colors.white,
                          textStyle: TextStyle(
                            fontSize: sy(16).clamp(12.0, 17.0),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: Text(l10n.goBack),
                      ),
                    ),
                  ),
                  Positioned(
                    top: sy(440),
                    left: sx(32),
                    child: SizedBox(
                      width: sx(311),
                      height: sy(64),
                      child: Text(
                        l10n.pageThreeTitle,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: sy(22).clamp(18.0, 24.0),
                          height: 32 / 22,
                          letterSpacing: 0,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: sy(514),
                    left: sx(32),
                    child: SizedBox(
                      width: sx(311),
                      height: sy(120),
                      child: Text(
                        l10n.pageThreeDescription,
                        style: TextStyle(
                          fontWeight: FontWeight.w400,
                          fontSize: sx(16),
                          height: 24 / 16,
                          letterSpacing: 0,
                          color: const Color(0xFFE6E6E6),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: sy(650),
                    left: sx(32),
                    child: SizedBox(
                      width: sx(47),
                      height: sy(5),
                      child: Row(
                        children: [
                          Container(
                            width: sx(11),
                            height: sy(5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                          SizedBox(width: sx(10)),
                          Container(
                            width: sx(26),
                            height: sy(5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: sy(721),
                    left: sx(32),
                    child: SizedBox(
                      width: sx(311),
                      height: sy(50),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(
                            context,
                          ).pushReplacementNamed(AppRouter.onboardingFour);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF2D6B52),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              sy(14).clamp(10.0, 16.0),
                            ),
                          ),
                        ),
                        child: Text(
                          l10n.getStarted,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: sy(16).clamp(14.0, 17.0),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

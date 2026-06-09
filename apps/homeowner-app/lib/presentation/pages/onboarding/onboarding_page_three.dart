import 'package:flutter/material.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/l10n/app_localizations.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';

class OnboardingPageThree extends StatefulWidget {
  const OnboardingPageThree({super.key});

  @override
  State<OnboardingPageThree> createState() => _OnboardingPageThreeState();
}

class _OnboardingPageThreeState extends State<OnboardingPageThree> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  void initState() {
    super.initState();
    debugPrint('[STARTUP_FLOW] OnboardingPageThree.initState');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : null,
        gradient: isDark
            ? null
            : const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
              ),
      ),
      builder: (context, data) {
        final l10n = AppLocalizations.of(context);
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
            if (isDark)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: Color(0x42000000),
                  ),
                ),
              ),
            Positioned(
              top: data.sy(106),
              left: data.sx(59),
              child: SizedBox(
                width: data.sx(257),
                height: data.sy(334),
                child: Image.asset(
                  'assets/images/onboarding_page_3_hero.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: data.sy(54),
              left: data.sx(258),
              child: SizedBox(
                width: data.sx(84),
                height: data.sy(32),
                child: TextButton(
                  onPressed: () {
                    debugPrint(
                      '[STARTUP_FLOW] OnboardingPageThree GoBack -> '
                      'pushReplacementNamed(${AppRouter.onboardingTwo})',
                    );
                    Navigator.of(
                      context,
                    ).pushReplacementNamed(AppRouter.onboardingTwo);
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: Colors.white,
                    textStyle: TextStyle(
                      fontSize: data.sp(16).clamp(12.0, 17.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(l10n.goBack),
                ),
              ),
            ),
            Positioned(
              top: data.sy(430),
              left: data.sx(32),
              child: SizedBox(
                width: data.sx(311),
                child: Text(
                  l10n.pageThreeTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(19).clamp(15.0, 21.0),
                    height: 1.28,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              top: data.sy(500),
              left: data.sx(32),
              child: SizedBox(
                width: data.sx(311),
                child: Text(
                  l10n.pageThreeDescription,
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: data.sp(13).clamp(11.0, 14.0),
                    height: 1.4,
                    color: const Color(0xFFE6E6E6),
                  ),
                ),
              ),
            ),
            Positioned(
              top: data.sy(634),
              left: data.sx(32),
              child: SizedBox(
                width: data.sx(47),
                height: data.sy(5),
                child: Row(
                  children: [
                    Container(
                      width: data.sx(11),
                      height: data.sy(5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(data.sr(999)),
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                    SizedBox(width: data.sx(10)),
                    Container(
                      width: data.sx(26),
                      height: data.sy(5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(data.sr(999)),
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: data.sy(704),
              left: data.sx(32),
              child: SizedBox(
                width: data.sx(311),
                height: data.sy(50),
                child: ElevatedButton(
                  onPressed: () async {
                    debugPrint(
                      '[STARTUP_FLOW] OnboardingPageThree GetStarted -> '
                      'setHasSeenOnboarding(true) then '
                      'pushReplacementNamed(${AppRouter.loginSignupOne})',
                    );
                    await LocalStorageService.instance.setHasSeenOnboarding(
                      true,
                    );
                    if (!context.mounted) return;
                    Navigator.of(
                      context,
                    ).pushReplacementNamed(AppRouter.loginSignupOne);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark
                        ? Colors.white
                        : Colors.white,
                    foregroundColor: isDark
                        ? Colors.black
                        : const Color(0xFF2D6B52),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        data.sr(14).clamp(10.0, 16.0),
                      ),
                    ),
                  ),
                  child: Text(
                    l10n.getStarted,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(16).clamp(14.0, 17.0),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

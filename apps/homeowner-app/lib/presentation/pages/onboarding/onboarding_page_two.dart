import 'package:app/app/router/app_router.dart';
import 'package:app/core/l10n/app_localizations.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:app/presentation/widgets/responsive_page.dart';

class OnboardingPageTwo extends StatefulWidget {
  const OnboardingPageTwo({super.key});

  @override
  State<OnboardingPageTwo> createState() => _OnboardingPageTwoState();
}

class _OnboardingPageTwoState extends State<OnboardingPageTwo> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  bool _didPrecacheNextHero = false;

  @override
  void initState() {
    super.initState();
    debugPrint('[STARTUP_FLOW] OnboardingPageTwo.initState');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecacheNextHero) return;
    _didPrecacheNextHero = true;
    precacheImage(
      const AssetImage('assets/images/onboarding_page_3_hero.png'),
      context,
    );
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
              top: data.sy(86),
              left: data.sx(45),
              child: SizedBox(
                width: data.sx(285),
                height: data.sy(370),
                child: Image.asset(
                  'assets/images/onboarding_page_2_hero.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(data.sr(16)),
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.person_outline_rounded,
                        size: data.sr(120).clamp(72.0, 140.0),
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: data.sy(54),
              left: data.sx(297),
              child: SizedBox(
                width: data.sx(60),
                height: data.sy(32),
                child: TextButton(
                  onPressed: () async {
                    debugPrint(
                      '[STARTUP_FLOW] OnboardingPageTwo Skip -> '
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
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: Colors.white,
                    textStyle: TextStyle(
                      fontSize: data.sp(18).clamp(12.0, 18.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(l10n.skip),
                ),
              ),
            ),
            Positioned(
              top: data.sy(450),
              left: data.sx(32),
              child: SizedBox(
                width: data.sx(311),
                child: Text(
                  l10n.pageTwoTitle,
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
              top: data.sy(510),
              left: data.sx(32),
              child: SizedBox(
                width: data.sx(311),
                child: Text(
                  l10n.pageTwoDescription,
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
              top: data.sy(632),
              left: data.sx(32),
              child: SizedBox(
                width: data.sx(47),
                height: data.sy(5),
                child: Row(
                  children: [
                    Container(
                      width: data.sx(26),
                      height: data.sy(5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(data.sr(999)),
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: data.sx(10)),
                    Container(
                      width: data.sx(11),
                      height: data.sy(5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(data.sr(999)),
                        color: Colors.white.withValues(alpha: 0.72),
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
                  onPressed: () {
                    debugPrint(
                      '[STARTUP_FLOW] OnboardingPageTwo Next -> '
                      'pushReplacementNamed(${AppRouter.onboardingThree})',
                    );
                    Navigator.of(context).pushReplacementNamed(
                      AppRouter.onboardingThree,
                    );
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
                    l10n.next,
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

import 'package:app/app/router/app_router.dart';
import 'package:app/core/l10n/app_localizations.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:flutter/material.dart';
import 'package:app/shared/presentation/responsive_page.dart';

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
    HomeownerLogger.info('startup_onboarding_page_visible', <String, Object?>{
      'feature': 'startup',
      'route': 'onboarding_two',
      'traceId': HomeownerLogger.ensureTraceId('startup'),
      'page': 'OnboardingPageTwo',
    });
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
        final screenWidth = data.width;
        final screenHeight = data.height;

        // Background effect image - cover or fill proportional to screen size
        final bgWidth = screenWidth * 1.73;
        final bgHeight = screenHeight * 1.03;
        final bgLeft = (screenWidth - bgWidth) / 2;
        final bgTop = -screenHeight * 0.034;

        // Hero Image - centered horizontally, sized proportionally
        final heroWidth = (screenWidth * 0.76).clamp(240.0, 480.0);
        final heroHeight = (screenHeight * 0.45).clamp(200.0, 420.0);
        final heroLeft = (screenWidth - heroWidth) / 2;
        final heroTop = screenHeight * 0.11;

        // Content Card (Title + Description + Indicators) Width
        final contentWidth = (screenWidth * 0.84).clamp(300.0, 600.0);
        final contentLeft = (screenWidth - contentWidth) / 2;

        return Stack(
          children: [
            Positioned(
              top: bgTop,
              left: bgLeft,
              width: bgWidth,
              height: bgHeight,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/images/onboarding_page_2_bg_effect.png',
                  fit: BoxFit.fill,
                ),
              ),
            ),
            if (isDark)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(color: Color(0x42000000)),
                ),
              ),
            Positioned(
              top: heroTop,
              left: heroLeft,
              width: heroWidth,
              height: heroHeight,
              child: Image.asset(
                'assets/images/onboarding_page_2_hero.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        (screenHeight * 0.02).clamp(12.0, 20.0),
                      ),
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.person_outline_rounded,
                      size: (screenHeight * 0.15).clamp(72.0, 140.0),
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  );
                },
              ),
            ),
            Positioned(
              top: screenHeight * 0.066,
              right: screenWidth * 0.08,
              child: SizedBox(
                width: (screenWidth * 0.16).clamp(50.0, 80.0),
                height: (screenHeight * 0.04).clamp(28.0, 40.0),
                child: TextButton(
                  onPressed: () async {
                    HomeownerLogger.uiAction(
                      'startup_onboarding_skip',
                      <String, Object?>{
                        'feature': 'startup',
                        'route': 'onboarding_two',
                        'traceId': HomeownerLogger.ensureTraceId('startup'),
                        'toRoute': AppRouter.homeOwnerInterface,
                      },
                    );
                    await OnboardingLocalDataSource.instance
                        .setHasSeenOnboarding(true);
                    if (!context.mounted) return;
                    AppRouter.go(context, AppRouter.homeOwnerInterface);
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: Colors.white,
                    textStyle: TextStyle(
                      fontSize: (screenHeight * 0.022).clamp(12.0, 18.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(l10n.skip),
                ),
              ),
            ),
            // Text Content (Title & Description grouped in a Column for responsiveness)
            Positioned(
              top: screenHeight * 0.58,
              left: contentLeft,
              width: contentWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.pageTwoTitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: (screenHeight * 0.024).clamp(16.0, 24.0),
                      height: 1.28,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.015),
                  Text(
                    l10n.pageTwoDescription,
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: (screenHeight * 0.016).clamp(12.0, 16.0),
                      height: 1.4,
                      color: const Color(0xFFE6E6E6),
                    ),
                  ),
                ],
              ),
            ),
            // Page Indicators
            Positioned(
              top: screenHeight * 0.78,
              left: contentLeft,
              child: SizedBox(
                height: screenHeight * 0.006,
                child: Row(
                  children: [
                    Container(
                      width: (screenWidth * 0.07).clamp(18.0, 36.0),
                      height: screenHeight * 0.006,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: (screenWidth * 0.026).clamp(6.0, 12.0)),
                    Container(
                      width: (screenWidth * 0.03).clamp(8.0, 16.0),
                      height: screenHeight * 0.006,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Next Button
            Positioned(
              bottom: screenHeight * 0.06,
              left: contentLeft,
              width: contentWidth,
              height: (screenHeight * 0.062).clamp(48.0, 56.0),
              child: ElevatedButton(
                onPressed: () {
                  HomeownerLogger.uiAction(
                    'startup_onboarding_next',
                    <String, Object?>{
                      'feature': 'startup',
                      'route': 'onboarding_two',
                      'traceId': HomeownerLogger.ensureTraceId('startup'),
                      'toRoute': AppRouter.onboardingThree,
                    },
                  );
                  AppRouter.go(context, AppRouter.onboardingThree);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF2D6B52),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      (screenHeight * 0.017).clamp(10.0, 16.0),
                    ),
                  ),
                ),
                child: Text(
                  l10n.next,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: (screenHeight * 0.02).clamp(14.0, 18.0),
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

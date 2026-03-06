import 'package:app/core/l10n/app_locale_controller.dart';
import 'package:flutter/material.dart';

class OnboardingPageFour extends StatelessWidget {
  const OnboardingPageFour({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final scaleX = width / _designWidth;
        final scaleY = height / _designHeight;
        final safePadding = MediaQuery.viewPaddingOf(context);

        double sx(double value) => value * scaleX;
        double sy(double value) => value * scaleY;
        final topOffset = (safePadding.top - sy(44)).clamp(0.0, 24.0);
        final bottomOffset = safePadding.bottom.clamp(0.0, 20.0);
        final blockHeight = sy(270).clamp(230.0, 290.0);
        final blockTop = sy(271).clamp(
          sy(190),
          (height - topOffset - bottomOffset - blockHeight).clamp(
            sy(170),
            sy(360),
          ),
        );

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
                    top: sy(-8),
                    left: 0,
                    child: Container(
                      width: width,
                      height: sy(445),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.1105, 1],
                          colors: [
                            Color.fromRGBO(0, 0, 0, 0.5),
                            Color.fromRGBO(0, 0, 0, 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: blockTop,
                    left: sx(22),
                    child: SizedBox(
                      width: sx(331),
                      height: blockHeight,
                      child: Column(
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Choose Language',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: sy(34).clamp(20.0, 34.0),
                                  height: 1.12,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: sy(6)),
                              Text(
                                'زبان منتخب کریں',
                                style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  fontSize: sy(23).clamp(16.0, 23.0),
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: sy(38).clamp(16.0, 38.0)),
                          _LanguageCard(
                            width: sx(331),
                            height: sy(80).clamp(64.0, 80.0),
                            title: 'English',
                            subtitle: 'English',
                            onTap: () => AppLocaleController.instance.setLocale(
                              const Locale('en'),
                            ),
                          ),
                          SizedBox(height: sy(12).clamp(8.0, 12.0)),
                          _LanguageCard(
                            width: sx(331),
                            height: sy(80).clamp(64.0, 80.0),
                            title: 'Urdu',
                            subtitle: 'اردو',
                            onTap: () => AppLocaleController.instance.setLocale(
                              const Locale('ur'),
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
        );
      },
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.width,
    required this.height,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final double width;
  final double height;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEDEDED),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final vPad = (constraints.maxHeight * 0.13).clamp(6.0, 10.0);
              final titleSize = (constraints.maxHeight * 0.23).clamp(
                13.0,
                16.0,
              );
              final subtitleSize = (constraints.maxHeight * 0.17).clamp(
                10.0,
                12.0,
              );
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: vPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: titleSize,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF111111),
                        height: 1.2,
                      ),
                    ),
                    SizedBox(
                      height: (constraints.maxHeight * 0.05).clamp(2.0, 4.0),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: subtitleSize,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF6E6E6E),
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

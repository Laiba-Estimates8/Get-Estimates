import 'package:app/core/l10n/app_locale_controller.dart';
import 'package:app/app/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:app/presentation/widgets/responsive_page.dart';

class OnboardingPageFour extends StatelessWidget {
  const OnboardingPageFour({super.key});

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
        final blockHeight = data.sy(270).clamp(220.0, 300.0);
        final blockTop = data
            .sy(271)
            .clamp(
              data.sy(190),
              (data.height - data.topOffset - data.bottomOffset - blockHeight)
                  .clamp(data.sy(170), data.sy(360)),
            );
        final blockViewportHeight =
            (data.height - data.topOffset - data.bottomOffset - blockTop).clamp(
              data.sy(200),
              data.sy(330),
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
              top: data.sy(-8),
              left: 0,
              child: Container(
                width: data.width,
                height: data.sy(445),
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
              left: data.sx(22),
              child: SizedBox(
                width: data.sx(331),
                height: blockViewportHeight,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.center,
                              child: Text(
                                'Choose Language',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: data.sp(34).clamp(20.0, 34.0),
                                  height: 1.12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: data.sy(6)),
                          SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.center,
                              child: Text(
                                'زبان منتخب کریں',
                                maxLines: 1,
                                softWrap: false,
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  fontSize: data.sp(23).clamp(16.0, 23.0),
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: data.sy(38).clamp(16.0, 38.0)),
                      _LanguageCard(
                        width: data.sx(331),
                        height: data.sy(80).clamp(64.0, 80.0),
                        title: 'English',
                        subtitle: 'English',
                        onTap: () {
                          AppLocaleController.instance.setLocale(
                            const Locale('en'),
                          );
                          Navigator.of(
                            context,
                          ).pushReplacementNamed(AppRouter.loginSignupOne);
                        },
                      ),
                      SizedBox(height: data.sy(12).clamp(8.0, 12.0)),
                      _LanguageCard(
                        width: data.sx(331),
                        height: data.sy(80).clamp(64.0, 80.0),
                        title: 'Urdu',
                        subtitle: 'اردو',
                        onTap: () {
                          AppLocaleController.instance.setLocale(
                            const Locale('ur'),
                          );
                          Navigator.of(
                            context,
                          ).pushReplacementNamed(AppRouter.loginSignupOne);
                        },
                      ),
                    ],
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
    final radius = (height * 0.1).clamp(6.0, 10.0);
    return Material(
      color: const Color(0xFFEDEDED),
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final vPad = (constraints.maxHeight * 0.13).clamp(6.0, 12.0);
              final hPad = (constraints.maxWidth * 0.04).clamp(10.0, 16.0);
              final titleSize = (constraints.maxHeight * 0.24).clamp(
                12.0,
                18.0,
              );
              final subtitleSize = (constraints.maxHeight * 0.18).clamp(
                9.0,
                13.0,
              );
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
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

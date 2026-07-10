import 'package:app/core/router/app_router.dart';
import 'package:app/core/localization/app_localizations.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class OnboardingPageTwo extends StatefulWidget {
  const OnboardingPageTwo({super.key});

  @override
  State<OnboardingPageTwo> createState() => _OnboardingPageTwoState();
}

class _OnboardingPageTwoState extends State<OnboardingPageTwo> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  bool _isSubmitting = false;

  Future<void> _handleGetStarted() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      await LocalStorageService.instance.setHasSeenOnboarding(true);
      if (!mounted) return;
      context.goNamed(AppRouter.fabricatorInterface);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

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
              top: data.sy(704),
              left: data.sx(32),
              child: SizedBox(
                width: data.sx(311),
                height: data.sy(50),
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleGetStarted,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF2D6B52),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        data.sr(14).clamp(10.0, 16.0),
                      ),
                    ),
                  ),
                  child: _isSubmitting
                      ? SizedBox(
                          width: data.sr(18).clamp(16.0, 18.0),
                          height: data.sr(18).clamp(16.0, 18.0),
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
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

import 'package:app/presentation/pages/onboarding/splash_page.dart';
import 'package:app/presentation/pages/onboarding/onboarding_page_two.dart';
import 'package:app/presentation/pages/onboarding/onboarding_page_three.dart';
import 'package:app/presentation/pages/onboarding/onboarding_page_four.dart';
import 'package:flutter/material.dart';

class AppRouter {
  static const splash = '/';
  static const onboardingTwo = '/onboarding-2';
  static const onboardingThree = '/onboarding-3';
  static const onboardingFour = '/onboarding-4';

  static const _transitionDuration = Duration(milliseconds: 180);

  static PageRouteBuilder<void> _buildRoute({
    required Widget child,
    required RouteSettings settings,
  }) {
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: _transitionDuration,
      reverseTransitionDuration: _transitionDuration,
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final offset = Tween<Offset>(
          begin: const Offset(0.02, 0),
          end: Offset.zero,
        ).animate(curved);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(position: offset, child: child),
        );
      },
    );
  }

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _buildRoute(child: const SplashPage(), settings: settings);
      case onboardingTwo:
        return _buildRoute(
          child: const OnboardingPageTwo(),
          settings: settings,
        );
      case onboardingThree:
        return _buildRoute(
          child: const OnboardingPageThree(),
          settings: settings,
        );
      case onboardingFour:
        return _buildRoute(
          child: const OnboardingPageFour(),
          settings: settings,
        );
      default:
        return _buildRoute(child: const SplashPage(), settings: settings);
    }
  }
}

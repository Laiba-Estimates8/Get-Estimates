import 'package:app/presentation/pages/onboarding/splash_page.dart';
import 'package:app/presentation/pages/onboarding/onboarding_page_two.dart';
import 'package:app/presentation/pages/onboarding/onboarding_page_three.dart';
import 'package:app/presentation/pages/onboarding/onboarding_page_four.dart';
import 'package:app/presentation/pages/auth/login_signup_page_one.dart';
import 'package:app/presentation/pages/auth/login_signup_page_two_choose_role.dart';
import 'package:app/presentation/pages/auth/login_signup_page_three_sign_up_form.dart';
import 'package:app/presentation/pages/auth/login_signup_page_four_phone_number.dart';
import 'package:app/presentation/pages/auth/login_signup_page_five_otp_verification.dart';
import 'package:app/presentation/pages/roles/fabricator_interface_page.dart';
import 'package:app/presentation/pages/roles/architect_interface_page.dart';
import 'package:flutter/material.dart';

class AppRouter {
  static const splash = '/';
  static const onboardingTwo = '/onboarding-2';
  static const onboardingThree = '/onboarding-3';
  static const onboardingFour = '/onboarding-4';
  static const loginSignupOne = '/login-signup-1';
  static const loginSignupTwoChooseRole = '/login-signup-2-choose-role';
  static const loginSignupThreeSignUpForm = '/login-signup-3-sign-up-form';
  static const loginSignupFourPhoneNumber = '/login-signup-4-phone-number';
  static const loginSignupFiveOtpVerification =
      '/login-signup-5-otp-verification';
  static const homeOwnerInterface = '/role/home-owner';
  static const fabricatorInterface = '/role/fabricator';
  static const architectInterface = '/role/architect';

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
      case loginSignupOne:
        return _buildRoute(
          child: const LoginSignupPageOne(),
          settings: settings,
        );
      case loginSignupTwoChooseRole:
        return _buildRoute(
          child: const LoginSignupPageTwoChooseRole(),
          settings: settings,
        );
      case loginSignupThreeSignUpForm:
        return _buildRoute(
          child: const LoginSignupPageThreeSignUpForm(),
          settings: settings,
        );
      case loginSignupFourPhoneNumber:
        return _buildRoute(
          child: const LoginSignupPageFourPhoneNumber(),
          settings: settings,
        );
      case loginSignupFiveOtpVerification:
        return _buildRoute(
          child: const LoginSignupPageFiveOtpVerification(),
          settings: settings,
        );
      case homeOwnerInterface:
        return _buildRoute(
          child: const LoginSignupPageThreeSignUpForm(),
          settings: settings,
        );
      case fabricatorInterface:
        return _buildRoute(
          child: const FabricatorInterfacePage(),
          settings: settings,
        );
      case architectInterface:
        return _buildRoute(
          child: const ArchitectInterfacePage(),
          settings: settings,
        );
      default:
        return _buildRoute(child: const SplashPage(), settings: settings);
    }
  }
}

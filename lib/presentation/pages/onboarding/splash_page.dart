import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:flutter/material.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _redirectDelay = Duration(seconds: 5);
  Timer? _redirectTimer;

  @override
  void initState() {
    super.initState();
    _redirectTimer = Timer(_redirectDelay, _goToPageTwo);
  }

  void _goToPageTwo() {
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRouter.onboardingTwo);
  }

  @override
  void dispose() {
    _redirectTimer?.cancel();
    super.dispose();
  }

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

        return Scaffold(
          backgroundColor: Colors.white,
          body: Padding(
            padding: EdgeInsets.only(top: topOffset, bottom: bottomOffset),
            child: Stack(
              children: [
                Positioned(
                  top: sy(254),
                  left: sx(30),
                  child: Container(
                    width: sx(315),
                    height: sy(303),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFFFFFF), Color(0xFFF0F5F3)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: sy(335),
                  left: sx(93),
                  child: SizedBox(
                    width: sx(188),
                    height: sy(141),
                    child: Image.asset(
                      'assets/images/logo_page1.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

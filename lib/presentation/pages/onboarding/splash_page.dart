import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:app/presentation/widgets/responsive_page.dart';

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
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: Colors.white,
      builder: (context, data) {
        return Stack(
          children: [
            Positioned(
              top: data.sy(254),
              left: data.sx(30),
              child: Container(
                width: data.sx(315),
                height: data.sy(303),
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
              top: data.sy(335),
              left: data.sx(93),
              child: SizedBox(
                width: data.sx(188),
                height: data.sy(141),
                child: Image.asset(
                  'assets/images/logo_page1.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

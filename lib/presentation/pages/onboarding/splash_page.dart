import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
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
  static const _redirectDelay = Duration(seconds: 2);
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
        return Center(
          child: SizedBox(
            width: data.sx(152).clamp(118.0, 170.0),
            height: data.sy(118).clamp(96.0, 132.0),
            child: Image.asset(
              'assets/images/ls_page_3_logo.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.primaryGrStart,
                    borderRadius: BorderRadius.circular(data.sr(16)),
                  ),
                  child: Center(
                    child: Text(
                      'ESTIMATES',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

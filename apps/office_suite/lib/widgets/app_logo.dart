import 'package:flutter/material.dart';

import 'package:office_suite/theme/app_theme.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    required this.size,
    this.scale = 1.0,
  });

  final double size;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: FittedBox(
        fit: BoxFit.contain,
        child: Transform.scale(
          scale: scale,
          child: Image.asset(
            'assets/images/app_logo.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.business_center,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

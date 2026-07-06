import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

/// Three-step railings / main-gate wizard (category → style → dimensions).
///
/// [currentStep] is the screen the user is on (0…2). Completed steps are solid
/// green, the **current** step is a green ring with a white center (never identical
/// to “all done”), and upcoming steps are grey. Connectors are green only after
/// a step is **finished** (segment *i* is green when [currentStep] > *i*).
class HomeOwnerWizardProgressStepper extends StatelessWidget {
  const HomeOwnerWizardProgressStepper({
    super.key,
    required this.data,
    required this.currentStep,
  });

  final ResponsivePageData data;
  final int currentStep;

  static const Color _upcoming = Color(0xFFD9D9D9);

  int get _step => currentStep.clamp(0, 2);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final slot = data.sr(18).clamp(16.0, 22.0);
    return SizedBox(
      width: data.sx(117).clamp(110.0, 117.0),
      child: Row(
        children: [
          SizedBox(
            width: slot,
            height: slot,
            child: Center(
              child: _WizardDot(index: 0, currentStep: _step, data: data),
            ),
          ),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: _step > 0
                  ? AppColors.primaryGrStart
                  : (isDark ? AppColors.darkSurfaceElevated : _upcoming),
            ),
          ),
          SizedBox(
            width: slot,
            height: slot,
            child: Center(
              child: _WizardDot(index: 1, currentStep: _step, data: data),
            ),
          ),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: _step > 1
                  ? AppColors.primaryGrStart
                  : (isDark ? AppColors.darkSurfaceElevated : _upcoming),
            ),
          ),
          SizedBox(
            width: slot,
            height: slot,
            child: Center(
              child: _WizardDot(index: 2, currentStep: _step, data: data),
            ),
          ),
        ],
      ),
    );
  }
}

class _WizardDot extends StatelessWidget {
  const _WizardDot({
    required this.index,
    required this.currentStep,
    required this.data,
  });

  final int index;
  final int currentStep;
  final ResponsivePageData data;

  bool get _completed => index < currentStep;
  bool get _current => index == currentStep;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final d = data.sr(10).clamp(8.0, 12.0);
    final ring = data.sr(14).clamp(12.0, 16.0);
    final stroke = data.sx(2.5).clamp(2.0, 3.0);

    if (_completed) {
      return Container(
        width: d,
        height: d,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primaryGrStart,
        ),
      );
    }
    if (_current) {
      return Container(
        width: ring,
        height: ring,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark ? AppColors.darkSurface : Colors.white,
          border: Border.all(color: AppColors.primaryGrStart, width: stroke),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryGrStart.withValues(alpha: 0.35),
              blurRadius: 4,
              spreadRadius: 0,
            ),
          ],
        ),
      );
    }
    return Container(
      width: d,
      height: d,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: HomeOwnerWizardProgressStepper._upcoming,
      ),
    );
  }
}

import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

/// Primary / Next CTA in [HomeOwnerProgressChromeFooter] wizards. Use the same
/// dimensions everywhere the progress + Next pattern appears.
class HomeOwnerWizardNextButton extends StatelessWidget {
  const HomeOwnerWizardNextButton({
    super.key,
    required this.data,
    this.label = 'Next',
    required this.onPressed,
    this.enabled = true,
    this.allowTapWhenVisuallyDisabled = false,
  });

  final ResponsivePageData data;
  final String label;
  final VoidCallback onPressed;

  /// When false, the button is styled as disabled (see [allowTapWhenVisuallyDisabled]).
  final bool enabled;

  /// If true, taps still call [onPressed] even when [enabled] is false (e.g. to run
  /// validation and show errors). Otherwise taps are dropped when not [enabled].
  final bool allowTapWhenVisuallyDisabled;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final w = homeOwnerWizardNextButtonWidth(data);
    final h = homeOwnerWizardNextButtonHeight(data);
    final r = homeOwnerWizardNextButtonRadius(data);
    final tappable = enabled || allowTapWhenVisuallyDisabled;

    return SizedBox(
      width: w,
      height: h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: enabled ? AppColors.primaryGrGradient : null,
          color: enabled
              ? null
              : (isDark
                    ? AppColors.darkSurfaceElevated
                    : const Color(0xFFE5E7EB)),
          borderRadius: BorderRadius.circular(r),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(r),
            onTap: tappable ? onPressed : null,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: enabled
                      ? Colors.white
                      : (isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF9CA3AF)),
                  fontSize: data.sp(13).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared sizing for the wizard Next (and Done) actions — smaller than the old 155×46.
double homeOwnerWizardNextButtonWidth(ResponsivePageData data) =>
    data.sx(112).clamp(100.0, 124.0);

double homeOwnerWizardNextButtonHeight(ResponsivePageData data) =>
    data.sy(38).clamp(34.0, 40.0);

double homeOwnerWizardNextButtonRadius(ResponsivePageData data) =>
    data.sr(10).clamp(9.0, 12.0);

import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Full-width CTA: posts estimate to [bid_projects] or shows disabled “posted” state.
class HomeOwnerMarketplaceCtaButton extends StatelessWidget {
  const HomeOwnerMarketplaceCtaButton({
    super.key,
    required this.data,
    required this.posted,
    required this.onPost,
    this.height,
    this.borderRadius,
  });

  final ResponsivePageData data;
  final bool posted;
  final VoidCallback onPost;
  final double? height;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final r = borderRadius ?? data.sr(12);
    final h = height ?? data.sy(46).clamp(42.0, 46.0);
    final disabled = posted;
    return SizedBox(
      width: double.infinity,
      height: h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: disabled
              ? const LinearGradient(
                  colors: [Color(0xFF9CA3AF), Color(0xFF6B7280)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                )
              : AppColors.primaryGrGradient,
          borderRadius: BorderRadius.circular(r),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(r),
            onTap: disabled ? null : onPost,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  disabled
                      ? Icons.check_circle_outline
                      : Icons.storefront_outlined,
                  color: Colors.white,
                  size: data.sr(18),
                ),
                SizedBox(width: data.sx(10)),
                Text(
                  disabled
                      ? 'Posted in Marketplace'
                      : 'Post in Marketplace',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

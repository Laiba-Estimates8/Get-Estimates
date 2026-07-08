import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/checkout/data/stores/cart_store.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

/// Floating cart button shown above [HomeOwnerBottomNav] when the cart has items.
///
/// Listens to [CartStore.instance.itemCountListenable] (a [ValueNotifier]) so
/// visibility and the badge update without rebuilding the host shell.
class HomeOwnerFloatingCartButton extends StatelessWidget {
  const HomeOwnerFloatingCartButton({
    super.key,
    required this.data,
    this.onTap,
  });

  final ResponsivePageData data;

  /// Defaults to pushing [AppRouter.homeOwnerCheckout] when omitted.
  final VoidCallback? onTap;

  static const _iconAsset = 'assets/images/home_owner_cart_icon.svg';
  static const _badgeColor = Color(0xFFE6452F);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: CartStore.instance.itemCountListenable,
      builder: (context, count, _) {
        if (count <= 0) return const SizedBox.shrink();
        return _buildButton(context, count);
      },
    );
  }

  Widget _buildButton(BuildContext context, int count) {
    final size = data.sr(58).clamp(52.0, 64.0);
    final iconSide = (size * 0.42).clamp(20.0, 28.0).toDouble();
    return Semantics(
      button: true,
      label: 'Open checkout',
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HomeownerLogger.uiAction(
                'shell_open_checkout_from_cart',
                <String, Object?>{
                  'feature': 'shell',
                  'route': AppRouter.homeOwnerCheckout,
                  'traceId': HomeownerLogger.activeTraceId,
                  'cartCount': count,
                },
              );
              if (onTap != null) {
                onTap!();
                return;
              }
              Navigator.of(context).pushNamed(AppRouter.homeOwnerCheckout);
            },
            customBorder: const CircleBorder(),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.primaryGrGradient,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: SizedBox(
                      width: iconSide,
                      height: iconSide,
                      child: const EmbeddedSvgPicture.asset(
                        _iconAsset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -2,
                  right: -2,
                  child: _CartCountBadge(
                    count: count,
                    side: (size * 0.40).clamp(18.0, 24.0).toDouble(),
                    fontSize: data.sp(11).clamp(9.5, 12.0),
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

class _CartCountBadge extends StatelessWidget {
  const _CartCountBadge({
    required this.count,
    required this.side,
    required this.fontSize,
  });

  final int count;
  final double side;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    return Container(
      constraints: BoxConstraints(minWidth: side, minHeight: side),
      padding: EdgeInsets.symmetric(horizontal: count > 9 ? 5 : 0),
      decoration: BoxDecoration(
        color: HomeOwnerFloatingCartButton._badgeColor,
        borderRadius: BorderRadius.circular(side),
        border: Border.all(color: Colors.white, width: 1.6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          height: 1.0,
        ),
      ),
    );
  }
}

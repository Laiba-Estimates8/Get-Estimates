import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Mint / sheet background — same pixel as [AppColors.background] and the home tab.
class HomeOwnerMintSheetColors {
  HomeOwnerMintSheetColors._();

  static const Color mintBackground = AppColors.background;
  static const Color sheetCard = Color(0xFFFFFFFF);

  /// Hairline border for inner option cards when they sit on the white sheet.
  static const Color innerCardBorder = Color(0xFFDEE5E1);
}

/// Messages hub pattern: back left, title right-aligned on the same row.
class HomeOwnerMintMessagesHeaderRow extends StatelessWidget {
  const HomeOwnerMintMessagesHeaderRow({
    super.key,
    required this.data,
    required this.title,
    required this.onBack,
  });

  final ResponsivePageData data;
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onBack,
          borderRadius: BorderRadius.circular(data.sr(10)),
          child: Container(
            width: data.sr(27).clamp(24.0, 27.0),
            height: data.sr(27).clamp(24.0, 27.0),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF1F1F39)),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: data.sr(13).clamp(11.0, 13.0),
              color: const Color(0xFF1F1F39),
            ),
          ),
        ),
        SizedBox(width: data.sx(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  title,
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(28).clamp(22.0, 28.0),
                    height: 24 / 28,
                    color: const Color(0xFF0A0A0A),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Header (title area) stays on mint; [sheetChild] scrolls inside a white rounded-top panel.
class HomeOwnerMintSheetBody extends StatelessWidget {
  const HomeOwnerMintSheetBody({
    super.key,
    required this.data,
    required this.header,
    required this.sheetChild,
    this.topPadding = 59,
    this.headerBottomGap = 20,
    this.headerHorizontalPadding = 16,
    this.sheetHorizontalPadding = 16,
    this.sheetTopPadding = 16,
    this.sheetBottomPadding = 24,
  });

  final ResponsivePageData data;
  /// Back button + titles (place in a horizontally padded column if needed).
  final Widget header;
  final Widget sheetChild;
  final double topPadding;
  final double headerBottomGap;
  final double headerHorizontalPadding;
  final double sheetHorizontalPadding;
  final double sheetTopPadding;
  final double sheetBottomPadding;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(24).clamp(18.0, 28.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            data.sx(headerHorizontalPadding),
            data.sy(topPadding),
            data.sx(headerHorizontalPadding),
            0,
          ),
          child: header,
        ),
        SizedBox(height: data.sy(headerBottomGap)),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: HomeOwnerMintSheetColors.sheetCard,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(radius),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                data.sx(sheetHorizontalPadding),
                data.sy(sheetTopPadding),
                data.sx(sheetHorizontalPadding),
                data.sy(sheetBottomPadding),
              ),
              child: sheetChild,
            ),
          ),
        ),
      ],
    );
  }
}

/// Paints [backdrop] behind the whole route, including the transparent strip under
/// [HomeOwnerBottomNav] / [HomeOwnerProgressChromeFooter] gesture insets, so the
/// Android window or theme [AppColors.background] never shows a mismatched bar.
class HomeOwnerFullBleedRouteBody extends StatelessWidget {
  const HomeOwnerFullBleedRouteBody({
    super.key,
    required this.backdrop,
    required this.child,
  });

  final Color backdrop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: ColoredBox(color: backdrop)),
        child,
      ],
    );
  }
}

/// Bottom padding for scrollables when [HomeOwnerBottomNav] or
/// [HomeOwnerProgressChromeFooter] overlays the sheet, matching
/// [HomeOwnerMainShell] (nav strip + system bottom inset).
class HomeOwnerStackedNavLayout {
  HomeOwnerStackedNavLayout._();

  static EdgeInsets scrollBottomOnly(
    BuildContext context,
    ResponsivePageData data,
  ) =>
      EdgeInsets.only(bottom: data.homeOwnerShellNavOverlayHeight(context));
}

/// Full-bleed route with [Positioned.fill] main content and floating bottom
/// chrome — same [Stack] pattern as [HomeOwnerMainShell] (content paints under
/// the bar; use [HomeOwnerStackedNavLayout.scrollBottomOnly] on scrollables).
class HomeOwnerStackedRouteWithBottomChrome extends StatelessWidget {
  const HomeOwnerStackedRouteWithBottomChrome({
    super.key,
    required this.backdrop,
    required this.main,
    required this.bottom,
  });

  final Color backdrop;
  final Widget main;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    return HomeOwnerFullBleedRouteBody(
      backdrop: backdrop,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: main),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Material(
              type: MaterialType.transparency,
              child: bottom,
            ),
          ),
        ],
      ),
    );
  }
}

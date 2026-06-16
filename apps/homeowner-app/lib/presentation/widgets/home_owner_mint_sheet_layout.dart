import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_back_title_header_row.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Mint / sheet background — same pixel as [AppColors.background] and the home tab.
class HomeOwnerMintSheetColors {
  HomeOwnerMintSheetColors._();

  static const Color mintBackground = AppColors.background;
  static const Color sheetCard = Color(0xFFFFFFFF);

  /// Hairline border for inner option cards when they sit on the white sheet.
  static const Color innerCardBorder = Color(0xFFDEE5E1);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color mintBackgroundOf(BuildContext context) =>
      isDark(context) ? AppColors.darkBackground : mintBackground;

  static Color sheetCardOf(BuildContext context) =>
      isDark(context) ? AppColors.darkSurface : sheetCard;

  static Color innerCardBorderOf(BuildContext context) =>
      isDark(context) ? AppColors.darkBorder : innerCardBorder;
}

/// Messages hub pattern: back left, title centred on the same row.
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
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: title,
      onBack: onBack,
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
    final sheetColor = HomeOwnerMintSheetColors.sheetCardOf(context);
    final resolvedHeaderHorizontalPadding = headerHorizontalPadding == 16
        ? homeOwnerTabletInset(data)
        : data.sx(headerHorizontalPadding);
    final resolvedSheetHorizontalPadding = sheetHorizontalPadding == 16
        ? homeOwnerTabletInset(data)
        : data.sx(sheetHorizontalPadding);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            resolvedHeaderHorizontalPadding,
            data.sy(topPadding),
            resolvedHeaderHorizontalPadding,
            0,
          ),
          child: header,
        ),
        SizedBox(height: data.sy(headerBottomGap)),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: sheetColor,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(radius),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                resolvedSheetHorizontalPadding,
                data.sy(sheetTopPadding),
                resolvedSheetHorizontalPadding,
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
      EdgeInsets.only(
        bottom:
            data.homeOwnerShellNavOverlayHeight(context) +
            (data.keyboardBottomInset > 0.5
                ? data.keyboardBottomInset + data.sy(12)
                : 0),
      );
}

/// Full-bleed route with [Positioned.fill] main content and floating bottom
/// chrome — same [Stack] pattern as [HomeOwnerMainShell] (content paints under
/// the bar; use [HomeOwnerStackedNavLayout.scrollBottomOnly] on scrollables).
class HomeOwnerStackedRouteWithBottomChrome extends StatelessWidget {
  const HomeOwnerStackedRouteWithBottomChrome({
    super.key,
    required this.data,
    required this.backdrop,
    required this.main,
    required this.bottom,
  });

  final ResponsivePageData data;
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
            bottom: data.keyboardBottomInset > 0.5
                ? data.keyboardBottomInset + data.sy(12)
                : 0,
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

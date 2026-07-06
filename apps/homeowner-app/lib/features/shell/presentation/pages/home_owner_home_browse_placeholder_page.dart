import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

/// Empty browse screen from the home category grid (third row). Keeps
/// [HomeOwnerBottomNav] visible like other stacked homeowner flows.
class HomeOwnerHomeBrowsePlaceholderPage extends StatelessWidget {
  const HomeOwnerHomeBrowsePlaceholderPage({super.key, required this.title});

  final String title;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackground,
      builder: (context, data) {
        return HomeOwnerStackedRouteWithBottomChrome(
          data: data,
          backdrop: HomeOwnerMintSheetColors.mintBackground,
          main: HomeOwnerMintSheetBody(
            data: data,
            sheetHorizontalPadding: 16,
            sheetTopPadding: 16,
            sheetBottomPadding: 20,
            header: HomeOwnerMintMessagesHeaderRow(
              data: data,
              title: title,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            sheetChild: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
                    context,
                    data,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: constraints.maxHeight,
                  ),
                );
              },
            ),
          ),
          bottom: HomeOwnerBottomNav(
            data: data,
            activeTab: HomeOwnerNavTab.home,
            disableActiveState: true,
            useViewPaddingBottomInset: true,
            onTabSelected: (i) =>
                HomeOwnerBottomNav.navigateToDashboardTab(context, i),
          ),
        );
      },
    );
  }
}

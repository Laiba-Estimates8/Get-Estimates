import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:flutter/material.dart';

class HomeownerBuildBoardsPage extends StatelessWidget {
  const HomeownerBuildBoardsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.of(context).canPop();

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          AppRouter.go(context, AppRouter.homeOwnerInterface);
        }
      },
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: isDark
            ? AppColors.darkBackground
            : const Color(0xFFF0F5F3),
        statusBarForegroundColor: isDark ? Colors.white : Colors.black,
        builder: (context, data) {
          final topRadius = data.sr(24);

          return Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      homeOwnerTabletInset(data),
                      data.sy(59) + 3,
                      homeOwnerTabletInset(data),
                      0,
                    ),
                    child: HomeOwnerMintMessagesHeaderRow(
                      data: data,
                      title: 'Build Boards',
                      onBack: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                          return;
                        }
                        AppRouter.go(context, AppRouter.homeOwnerInterface);
                      },
                    ),
                  ),
                  SizedBox(height: data.sy(20)),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(topRadius),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeOwnerBottomNav(
                  data: data,
                  activeTab: HomeOwnerNavTab.home,
                  disableActiveState: true,
                  useViewPaddingBottomInset: true,
                  onTabSelected: (i) =>
                      HomeOwnerBottomNav.navigateToDashboardTab(context, i),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

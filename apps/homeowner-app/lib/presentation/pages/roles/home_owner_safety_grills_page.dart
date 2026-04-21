import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/presentation/widgets/home_owner_progress_chrome_footer.dart';
import 'package:app/presentation/widgets/home_owner_wizard_progress_stepper.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
/// Railings & Grills sub-options. Tiles match [HomeOwnerLetsCalculateDoorsGatePage].
class HomeOwnerSafetyGrillsPage extends StatefulWidget {
  const HomeOwnerSafetyGrillsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerSafetyGrillsPage> createState() =>
      _HomeOwnerSafetyGrillsPageState();
}

class _HomeOwnerSafetyGrillsPageState extends State<HomeOwnerSafetyGrillsPage> {
  int _selectedIndex = -1;

  /// Same tile proportions as [HomeOwnerLetsCalculateDoorsGatePage].
  static const double _buttonDesignWidth = 1200;
  static const double _buttonDesignHeight = 665;

  static final _items = [
    _GrillsOptionItem(
      railingsGrillsLine: 'railings',
      label: 'Railings',
      svgAsset: HomeOwnerCategoryMap.safetyGrillsMain.svgAsset!,
      fallbackIcon: Icons.view_week_outlined,
    ),
    _GrillsOptionItem(
      railingsGrillsLine: 'safety_grills',
      label: 'Safety Grills',
      svgAsset: HomeOwnerCategoryMap.safetyGrillsMain.svgAsset!,
      fallbackIcon: Icons.grid_on_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
    final isProgressFlow = flowKind == 'safetyGrills' || flowKind == 'mainGate';

    return ResponsivePage(
      designWidth: HomeOwnerSafetyGrillsPage._designWidth,
      designHeight: HomeOwnerSafetyGrillsPage._designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackground,
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: HomeOwnerMintSheetBody(
                data: data,
                sheetHorizontalPadding: 16,
                sheetTopPadding: 16,
                sheetBottomPadding: 20,
                header: HomeOwnerMintMessagesHeaderRow(
                  data: data,
                  title: 'Railings & Grills',
                  onBack: () => Navigator.of(context).pop(),
                ),
                sheetChild: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: constraints.maxHeight),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int i = 0; i < _items.length; i++) ...[
                              _DoorsGateStyleOptionCard(
                                data: data,
                                designWidth: _buttonDesignWidth,
                                designHeight: _buttonDesignHeight,
                                item: _items[i],
                                selected: i == _selectedIndex,
                                onTap: () => _onChoiceTap(i, args),
                              ),
                              if (i != _items.length - 1)
                                SizedBox(height: data.sy(14)),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (isProgressFlow)
              _buildFooter(data)
            else
              HomeOwnerBottomNav(
                data: data,
                activeTab: HomeOwnerNavTab.home,
                disableActiveState: true,
                useViewPaddingBottomInset: true,
                onTabSelected: (i) =>
                    HomeOwnerBottomNav.navigateToDashboardTab(context, i),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFooter(ResponsivePageData data) {
    return HomeOwnerProgressChromeFooter(
      data: data,
      child: Row(
        children: [
          HomeOwnerWizardProgressStepper(data: data, currentStep: 0),
        ],
      ),
    );
  }

  Future<void> _onChoiceTap(int index, Map<String, dynamic> args) async {
    setState(() => _selectedIndex = index);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    final choice = _items[index];
    await Navigator.of(context).pushNamed(
      AppRouter.homeOwnerInspirationGallery,
      arguments: <String, dynamic>{
        ...args,
        'flowKind': RouteArgs.string(args, 'flowKind') ?? 'safetyGrills',
        'flowLabel':
            RouteArgs.string(args, 'flowLabel') ?? 'Railings & Grills',
        'materialType': RouteArgs.string(args, 'materialType') ?? 'UPVC',
        'railingsGrillsLine': choice.railingsGrillsLine,
      },
    );
    if (!mounted) return;
    setState(() => _selectedIndex = -1);
  }
}

/// Mirrors [HomeOwnerLetsCalculateDoorsGatePage] / [_NeedEstimateItem] (SVG path).
class _GrillsOptionItem {
  const _GrillsOptionItem({
    required this.railingsGrillsLine,
    required this.label,
    required this.svgAsset,
    required this.fallbackIcon,
  });

  final String railingsGrillsLine;
  final String label;
  final String svgAsset;
  final IconData fallbackIcon;
}

/// Copied from [HomeOwnerLetsCalculateDoorsGatePage] / [_NeedEstimateCard].
class _DoorsGateStyleOptionCard extends StatelessWidget {
  const _DoorsGateStyleOptionCard({
    required this.data,
    required this.designWidth,
    required this.designHeight,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final double designWidth;
  final double designHeight;
  final _GrillsOptionItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(8);
    return AspectRatio(
      aspectRatio: designWidth / designHeight,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? null : Colors.white,
              gradient: selected ? AppColors.primaryGrGradient : null,
              borderRadius: BorderRadius.circular(radius),
              border: selected
                  ? Border.all(color: Colors.white, width: 2)
                  : Border.all(
                      color: HomeOwnerMintSheetColors.innerCardBorder,
                      width: 1,
                    ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: data.sx(16),
                vertical: data.sy(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Center(
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final side = (c.maxHeight * 0.42)
                              .clamp(40.0, data.sr(88).clamp(72.0, 96.0));
                          return SizedBox(
                            width: side,
                            height: side,
                            child: EmbeddedSvgPicture.asset(
                              item.svgAsset,
                              fit: BoxFit.contain,
                              colorFilter: ColorFilter.mode(
                                selected ? Colors.white : Colors.black,
                                BlendMode.srcIn,
                              ),
                              placeholderBuilder: (context) => Center(
                                child: Icon(
                                  item.fallbackIcon,
                                  color:
                                      selected ? Colors.white : Colors.black,
                                  size: side * 0.72,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Text(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      color: selected
                          ? const Color(0xFFE6E6E6)
                          : const Color(0xFF161A1D),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

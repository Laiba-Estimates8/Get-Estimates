import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/presentation/widgets/home_owner_abstract_mint_option_card.dart';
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

class _HomeOwnerSafetyGrillsPageState extends State<HomeOwnerSafetyGrillsPage>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = -1;

  late final AnimationController _bgMotion;

  /// Same tile proportions as [HomeOwnerLetsCalculateDoorsGatePage].
  static const double _buttonDesignWidth = 1200;
  static const double _buttonDesignHeight = 665;

  static final _items = [
    _GrillsOptionItem(
      railingsGrillsLine: 'railings',
      label: 'Railings',
      svgAsset: HomeOwnerCategoryMap.safetyGrillsMain.svgAsset!,
      fallbackIcon: Icons.view_week_outlined,
      preserveSvgColors: HomeOwnerCategoryMap.safetyGrillsMain.preserveSvgColors,
    ),
    _GrillsOptionItem(
      railingsGrillsLine: 'safety_grills',
      label: 'Safety Grills',
      svgAsset: HomeOwnerCategoryMap.safetyGrillsMain.svgAsset!,
      fallbackIcon: Icons.grid_on_rounded,
      preserveSvgColors: HomeOwnerCategoryMap.safetyGrillsMain.preserveSvgColors,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _bgMotion = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _bgMotion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
    final isProgressFlow = flowKind == 'safetyGrills' || flowKind == 'mainGate';

    return ResponsivePage(
      designWidth: HomeOwnerSafetyGrillsPage._designWidth,
      designHeight: HomeOwnerSafetyGrillsPage._designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackground,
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
                              HomeOwnerAbstractMintOptionCard(
                                data: data,
                                designWidth: _buttonDesignWidth,
                                designHeight: _buttonDesignHeight,
                                backgroundAnimation: _bgMotion,
                                tileIndex: i,
                                selected: i == _selectedIndex,
                                onTap: () => _onChoiceTap(i, args),
                                label: _items[i].label,
                                iconBuilder:
                                    (context, {
                                      required side,
                                      required selected,
                                      required maxSide,
                                    }) {
                                  final item = _items[i];
                                  return homeOwnerMintTileEmbeddedSvg(
                                    asset: item.svgAsset,
                                    side: side,
                                    selected: selected,
                                    preserveSvgColors: item.preserveSvgColors,
                                    fallbackIcon: item.fallbackIcon,
                                  );
                                },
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

class _GrillsOptionItem {
  const _GrillsOptionItem({
    required this.railingsGrillsLine,
    required this.label,
    required this.svgAsset,
    required this.fallbackIcon,
    required this.preserveSvgColors,
  });

  final String railingsGrillsLine;
  final String label;
  final String svgAsset;
  final IconData fallbackIcon;
  final bool preserveSvgColors;
}

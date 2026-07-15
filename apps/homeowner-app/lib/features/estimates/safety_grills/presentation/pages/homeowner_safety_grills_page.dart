import 'package:app/app/router/app_router.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/shared/models/home_owner_category_map.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/shared/widgets/home_owner_abstract_mint_option_card.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_progress_chrome_footer.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_progress_stepper.dart';
import 'package:app/shared/presentation/responsive_page.dart';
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

  /// Static mint tile background: [home_owner_safety_grills_icon.svg] is very
  /// large (~800+ paths). A repeating [AnimationController] plus two SVG
  /// parses on the same route caused main-thread ANRs on mid-tier devices.
  static final Animation<double> _staticMintBackground =
      AlwaysStoppedAnimation<double>(0);

  /// Same tile proportions as [HomeOwnerLetsCalculateDoorsGatePage].
  static const double _buttonDesignWidth = 1200;
  static const double _buttonDesignHeight = 665;

  /// Source of truth: [HomeOwnerCategoryMap.railingsGrillsSubCategories]. Adding
  /// or renaming a Railings & Grills line here is a one-place change.
  static final _items = HomeOwnerCategoryMap.railingsGrillsSubCategories
      .map(
        (sub) => _GrillsOptionItem(
          railingsGrillsLine: sub.id,
          label: sub.label,
          svgAsset: sub.svgAsset,
          pngAsset: sub.pngAsset,
          fallbackIcon: _fallbackIconForLine(sub.id),
          preserveSvgColors: sub.preserveSvgColors,
        ),
      )
      .toList(growable: false);

  static IconData _fallbackIconForLine(String line) {
    switch (line) {
      case 'safety_grills':
        return Icons.grid_on_rounded;
      case 'railings':
      default:
        return Icons.view_week_outlined;
    }
  }

  @override
  void initState() {
    super.initState();
    final railingsSvg = HomeOwnerCategoryMap.railingsSub.svgAsset?.trim() ?? '';
    final safetyGrillsSvg =
        HomeOwnerCategoryMap.safetyGrillsSub.svgAsset?.trim() ?? '';
    // Preload SVGs only when this tile still uses them.
    if (railingsSvg.isNotEmpty) {
      embeddedSvgXmlForAsset(railingsSvg);
    }
    if (safetyGrillsSvg.isNotEmpty) {
      embeddedSvgXmlForAsset(safetyGrillsSvg);
    }
    // Reveal one heavy [SvgPicture] per frame after initial layout so we never
    // parse the same multi-hundred-path SVG twice on one UI-thread slice.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _svgRevealStage = 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _svgRevealStage = 2);
      });
    });
  }

  /// 0 = both tiles use lightweight icons; 1 = first tile SVG; 2 = both SVGs.
  int _svgRevealStage = 0;

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
    final isProgressFlow = flowKind == 'safetyGrills' || flowKind == 'mainGate';
    final backdropColor = HomeOwnerMintSheetColors.mintBackgroundOf(context);

    return ResponsivePage(
      designWidth: HomeOwnerSafetyGrillsPage._designWidth,
      designHeight: HomeOwnerSafetyGrillsPage._designHeight,
      backgroundColor: backdropColor,
      builder: (context, data) {
        return HomeOwnerStackedRouteWithBottomChrome(
          data: data,
          backdrop: backdropColor,
          main: HomeOwnerMintSheetBody(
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
                  padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
                    context,
                    data,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Builder(
                      builder: (context) {
                        final isTablet = data.width >= 700;
                        final useHorizontalTabletLayout =
                            isTablet && data.width > data.height;
                        final cards = <Widget>[
                          for (int i = 0; i < _items.length; i++)
                            RepaintBoundary(
                              child: HomeOwnerAbstractMintOptionCard(
                                data: data,
                                designWidth: _buttonDesignWidth,
                                designHeight: _buttonDesignHeight,
                                backgroundAnimation: _staticMintBackground,
                                tileIndex: i,
                                selected: i == _selectedIndex,
                                inRow: useHorizontalTabletLayout,
                                onTap: () => _onChoiceTap(i, args),
                                label: _items[i].label,
                                iconBuilder:
                                    (
                                      context, {
                                      required side,
                                      required selected,
                                      required maxSide,
                                    }) {
                                      final item = _items[i];
                                      if (_svgRevealStage <= i) {
                                        return Center(
                                          child: Icon(
                                            item.fallbackIcon,
                                            color: Colors.white.withValues(
                                              alpha: 0.85,
                                            ),
                                            size: side * 0.45,
                                          ),
                                        );
                                      }
                                      final pngAsset =
                                          item.pngAsset?.trim() ?? '';
                                      if (pngAsset.isNotEmpty) {
                                        final iconPx =
                                            (side *
                                                    MediaQuery.devicePixelRatioOf(
                                                      context,
                                                    ))
                                                .round()
                                                .clamp(64, 768);
                                        return RepaintBoundary(
                                          child: Image.asset(
                                            pngAsset,
                                            width: side,
                                            height: side,
                                            fit: BoxFit.contain,
                                            filterQuality: FilterQuality.low,
                                            cacheWidth: iconPx,
                                            cacheHeight: iconPx,
                                            errorBuilder:
                                                (context, error, stackTrace) =>
                                                    Icon(
                                                      item.fallbackIcon,
                                                      color: selected
                                                          ? Colors.white
                                                          : null,
                                                      size: side * 0.45,
                                                    ),
                                          ),
                                        );
                                      }
                                      if ((item.svgAsset?.trim() ?? '').isEmpty) {
                                        return Icon(
                                          item.fallbackIcon,
                                          color: selected
                                              ? Colors.white
                                              : null,
                                          size: side * 0.45,
                                        );
                                      }
                                      return homeOwnerMintTileEmbeddedSvg(
                                        asset: item.svgAsset!,
                                        side: side,
                                        selected: selected,
                                        preserveSvgColors:
                                            item.preserveSvgColors,
                                        fallbackIcon: item.fallbackIcon,
                                      );
                                    },
                              ),
                            ),
                        ];
                        if (useHorizontalTabletLayout) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              for (int i = 0; i < cards.length; i++) ...[
                                Expanded(child: cards[i]),
                                if (i != cards.length - 1)
                                  SizedBox(width: data.sx(12)),
                              ],
                            ],
                          );
                        }
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int i = 0; i < cards.length; i++) ...[
                              cards[i],
                              if (i != cards.length - 1)
                                SizedBox(height: data.sy(14)),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
          bottom: isProgressFlow
              ? _buildFooter(data)
              : HomeOwnerBottomNav(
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

  Widget _buildFooter(ResponsivePageData data) {
    return HomeOwnerProgressChromeFooter(
      data: data,
      child: Row(
        children: [HomeOwnerWizardProgressStepper(data: data, currentStep: 0)],
      ),
    );
  }

  Future<void> _onChoiceTap(int index, Map<String, dynamic> args) async {
    setState(() => _selectedIndex = index);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    final choice = _items[index];
    await AppRouter.push(
      context,
      AppRouter.homeOwnerInspirationGallery,
      arguments: <String, dynamic>{
        ...args,
        'flowKind': RouteArgs.string(args, 'flowKind') ?? 'safetyGrills',
        'flowLabel': RouteArgs.string(args, 'flowLabel') ?? 'Railings & Grills',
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
    this.svgAsset,
    this.pngAsset,
    required this.fallbackIcon,
    required this.preserveSvgColors,
  });

  final String railingsGrillsLine;
  final String label;
  final String? svgAsset;
  final String? pngAsset;
  final IconData fallbackIcon;
  final bool preserveSvgColors;
}

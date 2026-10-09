import 'package:app/app/router/app_router.dart';
import 'package:app/shared/models/home_owner_category_map.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/gestures.dart';
import 'package:app/features/layout_plans/presentation/widgets/plan_your_layout_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Architecture plot-size chooser driven by [HomeOwnerCategoryMap.architectureSubCategories]
/// (default: **5**, **8**, **10** Marla, **1**, **2** Kanal — no duplicate list here).
/// Plot rows use [`HomeOwnerCategoryMap.architecturePlotIconSvg`] (see admin
/// `architecturePlotIconSvg`).
class HomeOwnerExteriorPlotSizesPage extends StatefulWidget {
  const HomeOwnerExteriorPlotSizesPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerExteriorPlotSizesPage> createState() =>
      _HomeOwnerExteriorPlotSizesPageState();
}

class _HomeOwnerExteriorPlotSizesPageState
    extends State<HomeOwnerExteriorPlotSizesPage> {
  int _selectedIndex = -1;
  late final TapGestureRecognizer _customPlotLinkRecognizer;

  /// Single source of truth: [HomeOwnerCategoryMap.architectureSubCategories].
  List<_PlotOption> get _plots => [
    for (final c in HomeOwnerCategoryMap.architectureSubCategories)
      _PlotOption(id: c.id, label: c.label),
  ];

  static const Color _noteFill = Color(0xFFF0F7F7);
  static const Color _noteBorder = Color(0xFF94A3B0);
  static const Color _noteHeading = Color(0xFF4F7963);
  static const Color _noteBody = Color(0xFF5C7D6E);

  @override
  void initState() {
    super.initState();
    _customPlotLinkRecognizer = TapGestureRecognizer();
  }

  @override
  void dispose() {
    _customPlotLinkRecognizer.dispose();
    super.dispose();
  }

  void _showCustomPlotSizeSheet(BuildContext context, ResponsivePageData data) {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              data.sx(20),
              data.sy(20),
              data.sx(20),
              data.sy(16) + MediaQuery.paddingOf(ctx).bottom,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(data.sr(20)),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 16,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Your plot size',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: data.sp(18).clamp(16.0, 18.0),
                    color: const Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: data.sy(6)),
                Text(
                  'Tell us your size so we can tailor references for you.',
                  style: TextStyle(
                    fontSize: data.sp(13).clamp(11.0, 13.0),
                    color: const Color(0xFF64748B),
                    height: 1.35,
                  ),
                ),
                SizedBox(height: data.sy(14)),
                TextField(
                  controller: controller,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: 'e.g. 7 Marla, 12 Marla',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(data.sr(12)),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(data.sr(12)),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(data.sr(12)),
                      borderSide: const BorderSide(
                        color: Color(0xFF4E8F70),
                        width: 1.5,
                      ),
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: data.sx(14),
                      vertical: data.sy(14),
                    ),
                  ),
                ),
                SizedBox(height: data.sy(18)),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4E8F70),
                    padding: EdgeInsets.symmetric(vertical: data.sy(14)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(data.sr(12)),
                    ),
                  ),
                  onPressed: () {
                    final typed = controller.text.trim();
                    Navigator.of(ctx).pop();
                    Future.microtask(() {
                      if (!context.mounted) return;
                      AppRouter.push(
                        context,
                        AppRouter.homeOwnerInspirationGallery,
                        arguments: {
                          'flowKind': 'exteriorPlotAll',
                          if (typed.isNotEmpty) 'flowLabel': typed,
                        },
                      );
                    });
                  },
                  child: Text(
                    'Get your reference',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(15).clamp(13.0, 15.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final routeBackdrop = HomeOwnerMintSheetColors.mintBackgroundOf(context);
    return ResponsivePage(
      designWidth: HomeOwnerExteriorPlotSizesPage._designWidth,
      designHeight: HomeOwnerExteriorPlotSizesPage._designHeight,
      backgroundColor: routeBackdrop,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        _customPlotLinkRecognizer.onTap = () {
          _showCustomPlotSizeSheet(context, data);
        };

        final titleStyle = TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: data.sp(15).clamp(13.0, 15.0),
          color: isDark ? AppColors.darkText : _noteHeading,
          height: 1.35,
        );
        final bodyStyle = TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: data.sp(13).clamp(11.0, 13.0),
          color: isDark ? AppColors.darkMutedText : _noteBody,
          height: 1.45,
        );
        final linkStyle = bodyStyle.copyWith(
          decoration: TextDecoration.underline,
          decorationColor: _noteBody,
        );

        return HomeOwnerStackedRouteWithBottomChrome(
          data: data,
          backdrop: routeBackdrop,
          main: HomeOwnerMintSheetBody(
            data: data,
            sheetBottomPadding: 20,
            header: HomeOwnerMintMessagesHeaderRow(
              data: data,
              title: HomeOwnerCategoryMap.homeThirdRowArchitecture.label,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            sheetChild: ListView(
              padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
                context,
                data,
              ),
              children: [
                const PlanYourLayoutButton(),
                SizedBox(height: data.sy(16)),
                for (var i = 0; i < _plots.length; i++) ...[
                  if (i > 0) SizedBox(height: data.sy(10)),
                  _PlotRowCard(
                    data: data,
                    item: _plots[i],
                    selected: i == _selectedIndex,
                    onTap: () {
                      setState(() => _selectedIndex = i);
                      final item = _plots[i];
                      AppRouter.push(
                        context,
                        AppRouter.homeOwnerInspirationGallery,
                        arguments: {
                          'flowKind': 'exteriorPlot',
                          'flowLabel': item.label,
                          'exteriorPlotId': item.id,
                        },
                      );
                    },
                  ),
                ],
                SizedBox(height: data.sy(16)),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(data.sx(20)),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : _noteFill,
                    borderRadius: BorderRadius.circular(data.sr(14)),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : _noteBorder,
                    ),
                  ),
                  child: Text.rich(
                    TextSpan(
                      style: bodyStyle,
                      children: [
                        TextSpan(text: 'Note:\n', style: titleStyle),
                        const TextSpan(text: 'If you have '),
                        TextSpan(
                          text: 'different plot size',
                          style: linkStyle,
                          recognizer: _customPlotLinkRecognizer,
                        ),
                        const TextSpan(
                          text:
                              ', you can connect to our team with proper '
                              'architect assistance.',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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

class _PlotRowCard extends StatelessWidget {
  const _PlotRowCard({
    required this.data,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final _PlotOption item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(18),
          vertical: data.sy(18),
        ),
        decoration: BoxDecoration(
          color: selected
              ? null
              : (isDark
                    ? AppColors.darkSurface
                    : HomeOwnerMintSheetColors.sheetCard),
          gradient: selected ? AppColors.primaryGrGradient : null,
          borderRadius: BorderRadius.circular(data.sr(8)),
          border: Border.all(
            color: HomeOwnerMintSheetColors.innerCardBorderOf(context),
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: data.sr(48).clamp(44.0, 48.0),
              height: data.sr(48).clamp(44.0, 48.0),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.2)
                    : (isDark
                          ? AppColors.darkSurfaceElevated
                          : const Color(0xFFF0F5F3)),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: SvgPicture.asset(
                HomeOwnerCategoryMap.architecturePlotIconSvg,
                width: data.sr(28).clamp(22.0, 30.0),
                height: data.sr(28).clamp(22.0, 30.0),
                fit: BoxFit.contain,
                colorFilter: ColorFilter.mode(
                  selected ? Colors.white : AppColors.primaryGrStart,
                  BlendMode.srcIn,
                ),
              ),
            ),
            SizedBox(width: data.sx(16)),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  fontSize: data.sp(16).clamp(14.0, 16.0),
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? Colors.white
                      : (isDark ? AppColors.darkText : AppColors.text),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlotOption {
  const _PlotOption({required this.id, required this.label});

  final String id;
  final String label;
}

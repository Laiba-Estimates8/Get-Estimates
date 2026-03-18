import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class HomeOwnerSafetyGrillsStylePage extends StatefulWidget {
  const HomeOwnerSafetyGrillsStylePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerSafetyGrillsStylePage> createState() =>
      _HomeOwnerSafetyGrillsStylePageState();
}

class _HomeOwnerSafetyGrillsStylePageState
    extends State<HomeOwnerSafetyGrillsStylePage> {
  int? _selectedStyleIndex;
  bool _didPrecache = false;

  static const _styles = [
    _SafetyGrillsStyleItem(label: 'Modern'),
    _SafetyGrillsStyleItem(label: 'Traditional'),
    _SafetyGrillsStyleItem(label: 'Classic'),
    _SafetyGrillsStyleItem(label: 'Luxury'),
  ];

  static const _styleCardAsset = 'assets/images/safety_grills_style_bg.png';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecache) return;
    _didPrecache = true;
    precacheImage(const AssetImage(_styleCardAsset), context);
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
    final flowLabel = RouteArgs.string(args, 'flowLabel') ?? 'Safety Grills';
    final styleTitle = '$flowLabel Style';
    final styleSubtitle = 'Choose your $flowLabel Style';
    final isProgressFlow = flowKind == 'safetyGrills' || flowKind == 'mainGate';

    return ResponsivePage(
      designWidth: HomeOwnerSafetyGrillsStylePage._designWidth,
      designHeight: HomeOwnerSafetyGrillsStylePage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final footerHeight = data.sy(64).clamp(58.0, 68.0);
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final isNextEnabled = _selectedStyleIndex != null;
        final responsiveNavSpacer = isProgressFlow
            ? data.height * 0.24
            : data.height * 0.08;
        final stickyNavHeight = isProgressFlow ? footerHeight : bottomNavHeight;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: stickyNavHeight,
              child: IgnorePointer(
                child: Container(
                  height: responsiveNavSpacer,
                  color: Colors.transparent,
                ),
              ),
            ),
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                (isProgressFlow ? footerHeight : bottomNavHeight) +
                    data.sy(20) +
                    responsiveNavSpacer,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(27)),
                  Center(
                    child: Text(
                      styleTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(40).clamp(26.0, 40.0),
                        shadows: const [
                          Shadow(
                            color: Color(0x40000000),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(12)),
                  Center(
                    child: Text(
                      styleSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF646464),
                        fontWeight: FontWeight.w500,
                        fontSize: data.sp(16).clamp(13.0, 16.0),
                        shadows: const [
                          Shadow(
                            color: Color(0x30000000),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(64)),
                  Center(
                    child: SizedBox(
                      width: data.sx(268).clamp(256.0, 280.0),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _styles.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: data.sx(12),
                          mainAxisSpacing: data.sy(13),
                          childAspectRatio: 128 / 135,
                        ),
                        itemBuilder: (context, index) {
                          final style = _styles[index];
                          final selected = index == _selectedStyleIndex;
                          return InkWell(
                            borderRadius: BorderRadius.circular(data.sr(16)),
                            onTap: () {
                              if (!isProgressFlow) {
                                _goToInspirationGallery(
                                  selectedStyle: style.label,
                                  flowKind: flowKind,
                                  flowLabel: flowLabel,
                                );
                                return;
                              }
                              setState(() => _selectedStyleIndex = index);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  data.sr(16),
                                ),
                                border: selected
                                    ? Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      )
                                    : null,
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x40000000),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                                image: const DecorationImage(
                                  image: AssetImage(_styleCardAsset),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    data.sr(16),
                                  ),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.18),
                                    ],
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    style.label,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: data.sp(14).clamp(12.0, 14.0),
                                      fontWeight: FontWeight.w700,
                                      shadows: const [
                                        Shadow(
                                          color: Color(0x66000000),
                                          blurRadius: 4,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  // Transparent responsive spacer keeps footer visually pinned
                  // while preserving scroll room above the sticky navbar.
                  SizedBox(height: responsiveNavSpacer),
                ],
              ),
            ),
            if (isProgressFlow)
              Positioned(
                left: 0,
                right: 0,
                bottom: -data.bottomOffset,
                child: _buildFooter(data, isNextEnabled, flowKind, flowLabel),
              )
            else
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeOwnerBottomNav(
                  data: data,
                  activeTab: HomeOwnerNavTab.home,
                  includeBottomInset: false,
                  disableActiveState: true,
                ),
              ),
          ],
        );
      },
    );
  }

  void _goToInspirationGallery({
    required String selectedStyle,
    required String flowKind,
    required String flowLabel,
  }) {
    Navigator.of(context).pushNamed(
      AppRouter.homeOwnerInspirationGallery,
      arguments: {
        'materialType': 'UPVC',
        if (flowKind == 'mainGate')
          'mainGateStyle': selectedStyle
        else if (flowKind == 'safetyGrills')
          'safetyGrillsStyle': selectedStyle
        else
          'selectedStyle': selectedStyle,
        'flowKind': flowKind,
        'flowLabel': flowLabel,
      },
    );
  }

  Widget _buildTopBar(ResponsivePageData data) {
    return SizedBox(
      height: data.sy(32).clamp(30.0, 36.0),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: Container(
              width: data.sr(27).clamp(24.0, 27.0),
              height: data.sr(27).clamp(24.0, 27.0),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF090909)),
                borderRadius: BorderRadius.circular(data.sr(10)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: data.sr(13).clamp(11.0, 13.0),
                color: const Color(0xFF090909),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(
    ResponsivePageData data,
    bool isNextEnabled,
    String flowKind,
    String flowLabel,
  ) {
    final navHeight = data.sy(64).clamp(58.0, 68.0);
    final totalFooterHeight = navHeight + data.bottomOffset;
    return Container(
      height: totalFooterHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(data.sr(16)),
          topRight: Radius.circular(data.sr(16)),
        ),
        boxShadow: const [BoxShadow(color: Color(0x266E6BE8), blurRadius: 15)],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          data.sx(25),
          0,
          data.sx(12),
          data.bottomOffset,
        ),
        child: Row(
          children: [
            _ProgressStepper(data: data, activeStep: 1),
            const Spacer(),
            SizedBox(
              width: data.sx(155).clamp(140.0, 155.0),
              height: data.sy(46).clamp(42.0, 46.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: isNextEnabled ? AppColors.primaryGrGradient : null,
                  color: isNextEnabled ? null : const Color(0xFFAAB2B7),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  onTap: isNextEnabled
                      ? () {
                          _goToInspirationGallery(
                            selectedStyle: _styles[_selectedStyleIndex!].label,
                            flowKind: flowKind,
                            flowLabel: flowLabel,
                          );
                        }
                      : null,
                  child: Center(
                    child: Text(
                      'Next',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(14).clamp(13.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SafetyGrillsStyleItem {
  const _SafetyGrillsStyleItem({required this.label});
  final String label;
}

class _FooterDot extends StatelessWidget {
  const _FooterDot({required this.active, required this.data});

  final bool active;
  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: data.sr(10),
      height: data.sr(10),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? const Color(0xFF4C8F70) : const Color(0xFFD9D9D9),
      ),
    );
  }
}

class _ProgressStepper extends StatelessWidget {
  const _ProgressStepper({required this.data, required this.activeStep});

  final ResponsivePageData data;
  final int activeStep;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: data.sx(117).clamp(110.0, 117.0),
      child: Row(
        children: [
          _FooterDot(active: activeStep >= 0, data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: activeStep >= 1
                  ? const Color(0xFF4C8F70)
                  : const Color(0xFFD9D9D9),
            ),
          ),
          _FooterDot(active: activeStep >= 1, data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: activeStep >= 2
                  ? const Color(0xFF4C8F70)
                  : const Color(0xFFD9D9D9),
            ),
          ),
          _FooterDot(active: activeStep >= 2, data: data),
        ],
      ),
    );
  }
}

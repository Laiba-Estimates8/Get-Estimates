import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

final ValueNotifier<int> _homeBannerIndex = ValueNotifier<int>(0);
final ValueNotifier<int?> _quickTabSelection = ValueNotifier<int?>(null);

class HomeOwnerInterfacePage extends StatelessWidget {
  const HomeOwnerInterfacePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF2F4F3),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final isTablet = data.width >= 700;
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final contentHorizontalPadding = isTablet
            ? (data.width * 0.06).clamp(24.0, 64.0).toDouble()
            : data.sx(32).clamp(20.0, 32.0).toDouble();
        final estimatorWidth = isTablet
            ? (data.width - (contentHorizontalPadding * 2)).clamp(540.0, 980.0)
                  as double
            : data.sx(311).clamp(280.0, 311.0);
        const estimates = [
          _EstimateItemData(
            title: 'Residential Project',
            dateText: 'Jun 14, 2024',
          ),
          _EstimateItemData(
            title: 'Commercial Building',
            dateText: 'Jun 7, 2024',
          ),
          _EstimateItemData(
            title: 'Villa Windows',
            dateText: 'May 27, 2024',
          ),
        ];
        return Stack(
          children: [
            SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                0,
                0,
                0,
                bottomNavHeight + data.sy(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HeroSection(data: data),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      contentHorizontalPadding,
                      0,
                      contentHorizontalPadding,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _QuickTabs(
                          data: data,
                          onChanged: (index) {
                            _quickTabSelection.value = index;
                          },
                        ),
                        SizedBox(height: data.sy(26)),
                        Align(
                          alignment: Alignment.center,
                          child: SizedBox(
                            width: estimatorWidth,
                            child: ValueListenableBuilder<int?>(
                              valueListenable: _quickTabSelection,
                              builder: (context, selectedIndex, _) {
                                return _EstimatorCard(
                                  data: data,
                                  isTablet: isTablet,
                                  isAutoSlideEnabled: selectedIndex != null,
                                );
                              },
                            ),
                          ),
                        ),
                        SizedBox(height: data.sy(14)),
                        Row(
                          children: [
                            Text(
                              'My Estimates',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: data.sp(18).clamp(14.0, 18.0),
                                color: const Color(0xFF101010),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '5 Folders',
                              style: TextStyle(
                                fontWeight: FontWeight.w400,
                                fontSize: data.sp(11).clamp(9.0, 11.0),
                                color: const Color(0xFF6B6B6B),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: data.sy(8)),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: estimates.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isTablet ? 3 : 1,
                            crossAxisSpacing: data.sx(10).clamp(8.0, 16.0),
                            mainAxisSpacing: data.sy(10).clamp(8.0, 14.0),
                            childAspectRatio: isTablet ? 2.95 : 2.35,
                          ),
                          itemBuilder: (context, index) {
                            final item = estimates[index];
                            return _EstimateListTile(
                              data: data,
                              title: item.title,
                              dateText: item.dateText,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _BottomNavBar(data: data),
            ),
            Positioned(
              right: data.sx(22),
              bottom: bottomNavHeight - data.sy(10),
              child: Container(
                width: data.sx(56).clamp(48.0, 56.0),
                height: data.sy(56).clamp(48.0, 56.0),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(data.sr(14)),
                    topRight: Radius.circular(data.sr(36)),
                    bottomLeft: Radius.circular(data.sr(36)),
                    bottomRight: Radius.circular(data.sr(42)),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: SizedBox(
                    width: data.sr(20).clamp(16.0, 20.0),
                    height: data.sr(20).clamp(16.0, 20.0),
                    child: SvgPicture.asset(
                      'assets/images/home_owner_floating_icon.svg',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final isTablet = data.width >= 700;
    final dotsHeight = data.sy(9).clamp(7.0, 9.0);
    final sliderTop = data.sy(186).clamp(172.0, 198.0);
    final sliderHeight = isTablet
        ? data.sy(210).clamp(180.0, 250.0)
        : data.sy(165).clamp(150.0, 176.0);
    final sliderDotsTop = sliderTop + sliderHeight + data.sy(8);
    final heroHeight = sliderDotsTop + dotsHeight + (isTablet ? data.sy(24) : data.sy(8));

    return SizedBox(
      height: heroHeight,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: isTablet
                ? data.sy(152).clamp(132.0, 188.0)
                : data.sy(112).clamp(96.0, 118.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x00F2F4F3),
                    Color(0xFFF2F4F3),
                  ],
                  stops: [0.0, 0.55],
                ),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(data.sr(18)),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: data.sy(286).clamp(252.0, 298.0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/home_owner_header_bg.png',
                  fit: BoxFit.cover,
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xFF000000), Color(0x00000000)],
                      stops: [0.0, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: data.sx(21).clamp(14.0, 24.0),
            top: data.sy(30).clamp(20.0, 38.0),
            child: SizedBox(
              width: data.sx(152).clamp(128.0, 152.0),
              height: data.sy(49).clamp(42.0, 49.0),
              child: Image.asset(
                'assets/images/home_owner_logo.png',
                fit: BoxFit.contain,
                alignment: Alignment.centerLeft,
                errorBuilder: (context, error, stackTrace) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'ESTIMATES',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: data.sp(14).clamp(11.0, 14.0),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned(
            right: data.sx(12),
            top: data.sy(30).clamp(20.0, 38.0),
            height: data.sy(49).clamp(42.0, 49.0),
            child: Row(
              children: [
                InkWell(
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRouter.homeOwnerNotification),
                  borderRadius: BorderRadius.circular(data.sr(20)),
                  child: Padding(
                    padding: EdgeInsets.all(data.sr(4)),
                    child: Icon(
                      Icons.notifications_none,
                      color: Colors.white,
                      size: data.sr(28).clamp(24.0, 28.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: data.sx(60).clamp(36.0, 64.0),
            right: data.sx(32).clamp(20.0, 36.0),
            top: data.sy(94).clamp(80.0, 106.0),
            height: data.sy(34).clamp(28.0, 34.0),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _DelayedTypingGreeting(
                text: 'Hi Burhan Sharif!',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: data.sp(33).clamp(22.0, 33.0),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: sliderTop + data.sy(6),
            child: SizedBox(
              height: isTablet
                  ? data.sy(128).clamp(112.0, 150.0)
                  : data.sy(92).clamp(82.0, 92.0),
              child: Image.asset(
                'assets/images/home_owner_banner_back_gradient.png',
                fit: BoxFit.fill,
              ),
            ),
          ),
          Positioned(
            left: (data.width - data.sx(311)) / 2,
            top: sliderTop,
            child: SizedBox(
              width: data.sx(311),
              height: sliderHeight,
              child: _PromoBannerSlider(data: data),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: sliderDotsTop,
            child: ValueListenableBuilder<int>(
              valueListenable: _homeBannerIndex,
              builder: (context, activeIndex, _) {
                return SizedBox(
                  width: data.sx(57).clamp(48.0, 57.0),
                  height: data.sy(9).clamp(7.0, 9.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) {
                      final isActive = index == activeIndex;
                      return Padding(
                        padding: EdgeInsets.only(
                          right: index == 2 ? 0 : data.sx(15).clamp(10.0, 15.0),
                        ),
                        child: Container(
                          width: data.sr(9).clamp(7.0, 9.0),
                          height: data.sr(9).clamp(7.0, 9.0),
                          decoration: BoxDecoration(
                            color: isActive
                                ? const Color(0xFF4E8F70)
                                : const Color(0xFFE4E4E4),
                            shape: BoxShape.circle,
                          ),
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickTabs extends StatefulWidget {
  const _QuickTabs({required this.data, required this.onChanged});

  final ResponsivePageData data;
  final ValueChanged<int?> onChanged;

  @override
  State<_QuickTabs> createState() => _QuickTabsState();
}

class _QuickTabsState extends State<_QuickTabs> {
  int? _selectedIndex;

  static const _tabs = [
    _QuickTabItem(
      label: 'Doors & Gate',
      svgAsset: 'assets/images/home_owner_main_gate_icon.svg',
      pngAsset: 'assets/images/home_owner_main_gate_icon.png',
    ),
    _QuickTabItem(
      label: 'Windows',
      svgAsset: 'assets/images/home_owner_windows_icon.svg',
    ),
    _QuickTabItem(
      label: 'Safety Grils',
      svgAsset: 'assets/images/home_owner_safety_grills_icon.svg',
    ),
    _QuickTabItem(
      label: 'Wardrobe & Panels',
      svgAsset: 'assets/images/home_owner_wardrobes_panels_icon.svg',
    ),
    _QuickTabItem(
      label: 'Space Designer',
      svgAsset: 'assets/images/home_owner_space_designer_icon.svg',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isTablet = data.width >= 700;
    final tabGap = data.sx(8).clamp(6.0, 10.0);
    final tabs = List.generate(
      _tabs.length,
      (index) {
        final item = _tabs[index];
        return _TabChip(
          data: data,
          label: item.label,
          svgAsset: item.svgAsset,
          pngAsset: item.pngAsset,
          selected: _selectedIndex == index,
          onTap: () {
            setState(() => _selectedIndex = index);
            widget.onChanged(_selectedIndex);
          },
        );
      },
    );

    if (isTablet) {
      return SizedBox(
        height: data.sy(90).clamp(84.0, 104.0),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(tabs.length, (index) {
              return Padding(
                padding: EdgeInsets.only(right: index == tabs.length - 1 ? 0 : tabGap),
                child: tabs[index],
              );
            }),
          ),
        ),
      );
    }

    return SizedBox(
      height: data.sy(88).clamp(82.0, 92.0),
      child: ListView.separated(
        padding: EdgeInsets.zero,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _tabs.length,
        separatorBuilder: (_, __) => const SizedBox.shrink(),
        itemBuilder: (context, index) => tabs[index],
      ),
    );
  }
}

class _PromoBannerSlider extends StatefulWidget {
  const _PromoBannerSlider({required this.data});

  final ResponsivePageData data;

  @override
  State<_PromoBannerSlider> createState() => _PromoBannerSliderState();
}

class _DelayedTypingGreeting extends StatefulWidget {
  const _DelayedTypingGreeting({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_DelayedTypingGreeting> createState() => _DelayedTypingGreetingState();
}

class _DelayedTypingGreetingState extends State<_DelayedTypingGreeting> {
  Timer? _replayTimer;
  Timer? _typingTimer;
  int _visibleChars = 0;

  @override
  void initState() {
    super.initState();
    _restartTypingCycle();
    _replayTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      _restartTypingCycle();
    });
  }

  void _restartTypingCycle() {
    _typingTimer?.cancel();
    setState(() {
      _visibleChars = 0;
    });
    _startTyping();
  }

  void _startTyping() {
    _typingTimer = Timer.periodic(const Duration(milliseconds: 85), (timer) {
      if (!mounted) return;
      if (_visibleChars >= widget.text.length) {
        timer.cancel();
        return;
      }
      setState(() {
        _visibleChars += 1;
      });
    });
  }

  @override
  void didUpdateWidget(covariant _DelayedTypingGreeting oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _restartTypingCycle();
    }
  }

  @override
  void dispose() {
    _replayTimer?.cancel();
    _typingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleText = widget.text.substring(0, _visibleChars);
    return Text(visibleText, maxLines: 1, style: widget.style);
  }
}

class _PromoBannerSliderState extends State<_PromoBannerSlider> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;

  static const _banners = [
    'assets/images/onboarding_page_2_hero.png',
    'assets/images/young_logo_bg.png',
    'assets/images/ls_page_1_bg.png',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % _banners.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return ClipRRect(
      borderRadius: BorderRadius.circular(data.sr(12)),
      child: PageView.builder(
        controller: _pageController,
        itemCount: _banners.length,
        onPageChanged: (index) {
          _homeBannerIndex.value = index;
          setState(() => _currentPage = index);
        },
        itemBuilder: (context, index) {
          return Container(
            color: Colors.black,
            child: Row(
              children: [
                Expanded(
                  flex: 11,
                  child: Image.asset(
                    _banners[index],
                    fit: BoxFit.cover,
                    height: double.infinity,
                  ),
                ),
                Expanded(
                  flex: 9,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x33000000), Color(0xFF000000)],
                      ),
                    ),
                    padding: EdgeInsets.fromLTRB(
                      data.sx(10),
                      data.sy(18),
                      data.sx(10),
                      data.sy(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Winter Sale',
                          style: TextStyle(
                            color: const Color(0xFFF5F5F3),
                            fontWeight: FontWeight.w500,
                            fontSize: data.sp(12).clamp(9.0, 12.0),
                          ),
                        ),
                        SizedBox(height: data.sy(4)),
                        Text(
                          '50% OFF',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: data.sp(30).clamp(16.0, 30.0),
                            height: 1,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: data.sx(12),
                            vertical: data.sy(6),
                          ),
                          decoration: BoxDecoration(
                          gradient: AppColors.primaryGrGradient,
                            borderRadius: BorderRadius.circular(data.sr(8)),
                          ),
                          child: Text(
                            'Book now',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(10).clamp(8.0, 10.0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.data,
    required this.label,
    required this.svgAsset,
    this.pngAsset,
    required this.onTap,
    this.selected = false,
  });

  final ResponsivePageData data;
  final String label;
  final String svgAsset;
  final String? pngAsset;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: data.sx(90).clamp(84.0, 94.0),
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: Container(
              width: data.sx(83).clamp(83.0, 83.0),
              height: data.sy(60).clamp(60.0, 60.0),
              decoration: BoxDecoration(
                color: selected ? null : Colors.white,
                gradient: selected ? AppColors.primaryGrGradient : null,
                borderRadius: BorderRadius.circular(data.sr(12)),
                border: Border.all(color: const Color(0xFFE0E3E1)),
              ),
              child: Center(
                child: SizedBox(
                  width: data.sr(34).clamp(28.0, 34.0),
                  height: data.sr(34).clamp(28.0, 34.0),
                  child: pngAsset != null
                      ? Image.asset(
                          pngAsset!,
                          fit: BoxFit.contain,
                          color:
                              selected ? Colors.white : const Color(0xFF4B8F6F),
                          colorBlendMode: BlendMode.srcIn,
                          errorBuilder: (context, error, stackTrace) {
                            return SvgPicture.asset(
                              svgAsset,
                              fit: BoxFit.contain,
                              colorFilter: ColorFilter.mode(
                                selected
                                    ? Colors.white
                                    : const Color(0xFF4B8F6F),
                                BlendMode.srcIn,
                              ),
                            );
                          },
                        )
                      : SvgPicture.asset(
                          svgAsset,
                          fit: BoxFit.contain,
                          colorFilter: ColorFilter.mode(
                            selected ? Colors.white : const Color(0xFF4B8F6F),
                            BlendMode.srcIn,
                          ),
                        ),
                ),
              ),
            ),
          ),
          SizedBox(height: data.sy(6)),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: const Color(0xFF202020),
              fontSize: data.sp(10).clamp(9.0, 11.0),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _QuickTabItem {
  const _QuickTabItem({
    required this.label,
    required this.svgAsset,
    this.pngAsset,
  });

  final String label;
  final String svgAsset;
  final String? pngAsset;
}

class _EstimatorCard extends StatefulWidget {
  const _EstimatorCard({
    required this.data,
    required this.isTablet,
    required this.isAutoSlideEnabled,
  });

  final ResponsivePageData data;
  final bool isTablet;
  final bool isAutoSlideEnabled;

  @override
  State<_EstimatorCard> createState() => _EstimatorCardState();
}

class _EstimatorCardState extends State<_EstimatorCard> {
  late PageController _pageController;
  Timer? _timer;
  int _currentIndex = 0;

  static const _slides = [
    'assets/images/home_owner_estimate_slide_a.png',
    'assets/images/home_owner_estimate_slide_b.png',
    'assets/images/home_owner_estimate_slide_c.png',
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _configureAutoSlide();
  }

  @override
  void didUpdateWidget(covariant _EstimatorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isAutoSlideEnabled != widget.isAutoSlideEnabled) {
      _configureAutoSlide();
    }
  }

  void _configureAutoSlide() {
    _timer?.cancel();
    if (!widget.isAutoSlideEnabled) return;

    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_pageController.hasClients) {
        _currentIndex = (_currentIndex + 1) % _slides.length;
        _pageController.animateToPage(
          _currentIndex,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutQuart,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return Container(
      height: widget.isTablet
          ? data.sy(240).clamp(200.0, 280.0)
          : data.sy(136).clamp(120.0, 142.0),
      color: Colors.transparent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth;

          // Responsive widths for the "Stacked" effect
          final layerWidths = [
            availableWidth * 0.94, // Front card
            availableWidth * 0.88, // Middle decorative card
            availableWidth * 0.82, // Back decorative card
          ];
          final layerTopStep = widget.isTablet ? data.sy(10) : data.sy(8);
          final layerHeight = widget.isTablet
              ? data.sy(200).clamp(164.0, 228.0)
              : data.sy(112).clamp(96.0, 112.0);

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              // 1. Decorative Background Layers
              for (int depth = 2; depth >= 1; depth--)
                Positioned(
                  top: depth * -layerTopStep,
                  child: _buildCardShell(
                    data: data,
                    width: layerWidths[depth],
                    height: layerHeight,
                    child: Container(color: const Color(0xFFF9F9F9)),
                  ),
                ),

              // 2. Main Sliding Front Layer
              Positioned(
                top: 0,
                child: _buildCardShell(
                  data: data,
                  width: layerWidths[0],
                  height: layerHeight,
                  child: PageView.builder(
                    controller: _pageController,
                    scrollDirection: Axis.vertical,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _slides.length,
                    itemBuilder: (context, index) {
                      return Image.asset(
                        _slides[index % _slides.length],
                        fit: BoxFit.cover,
                      );
                    },
                  ),
                ),
              ),

              // 3. Floating "Let's Calculate" Button
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildCalculateButton(context, data),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCardShell({
    required ResponsivePageData data,
    required double width,
    required double height,
    required Widget child,
  }) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(data.sr(26))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 15,
            spreadRadius: 1,
            offset: Offset.zero, // Shadow on all sides
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(top: Radius.circular(data.sr(26))),
        child: child,
      ),
    );
  }

  Widget _buildCalculateButton(BuildContext context, ResponsivePageData data) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pushNamed(AppRouter.homeOwnerLetsCalculate);
      },
      borderRadius: BorderRadius.circular(data.sr(10)),
      child: Container(
      height: data.sy(40).clamp(36.0, 44.0),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGrGradient,
        borderRadius: BorderRadius.circular(data.sr(10)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGrStart.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            'assets/images/home_owner_lets_calculate_icon.svg',
            height: data.sr(18),
          ),
          SizedBox(width: data.sx(10)),
          Text(
            'Let’s Calculate',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: data.sp(16).clamp(14.0, 16.0),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _EstimateListTile extends StatelessWidget {
  const _EstimateListTile({
    required this.data,
    required this.title,
    required this.dateText,
  });

  final ResponsivePageData data;
  final String title;
  final String dateText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(data.sx(10).clamp(8.0, 12.0)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: data.sr(36).clamp(32.0, 40.0),
                height: data.sr(36).clamp(32.0, 40.0),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8EEEC),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.home_work_outlined,
                  color: AppColors.primaryGrStart,
                  size: data.sr(20).clamp(16.0, 22.0),
                ),
              ),
              SizedBox(width: data.sx(8)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox.shrink(),
                  ],
                ),
              ),
              SizedBox(width: data.sx(8)),
              Text(
                dateText,
                style: TextStyle(
                  fontWeight: FontWeight.w400,
                  fontSize: data.sp(9).clamp(8.0, 10.0),
                  color: AppColors.primaryGrStart.withOpacity(0.7),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(6).clamp(4.0, 8.0)),
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(13).clamp(11.0, 14.0),
                    color: const Color(0xFF101010),
                  ),
                ),
              ),
              SizedBox(width: data.sx(8)),
              Container(
                width: data.sx(76).clamp(70.0, 88.0),
                height: data.sy(30).clamp(28.0, 34.0),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.remove_red_eye_outlined,
                      color: Colors.white,
                      size: data.sr(14).clamp(12.0, 16.0),
                    ),
                    SizedBox(width: data.sx(4)),
                    Text(
                      'View',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(10).clamp(9.0, 11.0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EstimateItemData {
  const _EstimateItemData({
    required this.title,
    required this.dateText,
  });

  final String title;
  final String dateText;
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.sy(64).clamp(58.0, 68.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(data.sr(16))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            svgAsset: 'assets/images/bottom_nav_home_icon.svg',
            label: 'Home',
            active: true,
          ),
          _NavItem(
            svgAsset: 'assets/images/bottom_nav_estimates_icon.svg',
            label: 'Estimates',
          ),
          _NavItem(
            svgAsset: 'assets/images/bottom_nav_projects_icon.svg',
            label: 'Projects',
          ),
          _NavItem(
            svgAsset: 'assets/images/bottom_nav_notification_icon.svg',
            label: 'Notification',
            onTap: () => Navigator.of(context).pushNamed(
              AppRouter.homeOwnerNotification,
            ),
          ),
          _NavItem(
            svgAsset: 'assets/images/bottom_nav_profile_icon.svg',
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.svgAsset,
    required this.label,
    this.active = false,
    this.onTap,
  });

  final String svgAsset;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: label == 'Notification'
                ? Icon(
                    active
                        ? Icons.notifications
                        : Icons.notifications_none_outlined,
                    size: 20,
                    color: active ? AppColors.primaryGrStart : const Color(0xFF9A9A9A),
                  )
                : SvgPicture.asset(
                    svgAsset,
                    fit: BoxFit.contain,
                    colorFilter: ColorFilter.mode(
                      active ? AppColors.primaryGrStart : const Color(0xFF9A9A9A),
                      BlendMode.srcIn,
                    ),
                  ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: active ? AppColors.primaryGrStart : const Color(0xFF9A9A9A),
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}


import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorAluminumPanelsDesignPage extends StatefulWidget {
  const FabricatorAluminumPanelsDesignPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _galleryRows = [
    [
      'assets/images/window_type_gallery_1.png',
      'assets/images/window_type_gallery_2.png',
      'assets/images/window_type_gallery_3.png',
    ],
    [
      'assets/images/window_type_gallery_4.png',
      'assets/images/window_type_gallery_5.png',
      'assets/images/window_type_gallery_6.png',
    ],
    [
      'assets/images/window_type_gallery_7.png',
      'assets/images/window_type_gallery_8.png',
      'assets/images/window_type_gallery_9.png',
    ],
  ];

  @override
  State<FabricatorAluminumPanelsDesignPage> createState() =>
      _FabricatorAluminumPanelsDesignPageState();
}

class _FabricatorAluminumPanelsDesignPageState
    extends State<FabricatorAluminumPanelsDesignPage> {
  bool _isDesignButtonSelected = false;
  bool _didPrecacheGallery = false;
  bool _didReadRouteArgs = false;
  String _folderIconId = EstimateFolderIcons.defaultId;
  int _panelCount = 1;
  int _selectedPanelIndex = 0;
  String _lengthText = '';
  String _heightText = '';
  String _estimateName = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didReadRouteArgs) {
      _didReadRouteArgs = true;
      final args = RouteArgs.fromContext(context);
      _folderIconId = EstimateFolderIcons.resolvedIdFromArgumentsMap(args);
      _panelCount = RouteArgs.intValue(args, 'panelCount') ?? 1;
      _selectedPanelIndex = RouteArgs.intValue(args, 'selectedPanelIndex') ?? 0;
      _lengthText = RouteArgs.string(args, 'length') ?? '';
      _heightText = RouteArgs.string(args, 'height') ?? '';
      _estimateName = RouteArgs.string(args, 'estimateName') ?? '';
    }
    if (_didPrecacheGallery) return;
    _didPrecacheGallery = true;
    for (final row in FabricatorAluminumPanelsDesignPage._galleryRows) {
      for (final imageAsset in row) {
        precacheImage(AssetImage(imageAsset), context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: FabricatorAluminumPanelsDesignPage._designWidth,
      designHeight: FabricatorAluminumPanelsDesignPage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final totalFooterHeight = data.homeOwnerBottomNavOuterHeight;
        final responsiveNavSpacer = (data.height * 0.22).clamp(120.0, 190.0);
        final cardVerticalOffset = (data.height * 0.10).clamp(30.0, 82.0);
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: totalFooterHeight,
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
                totalFooterHeight + data.sy(20),
              ),
              child: Column(
                children: [
                  _buildTopBar(context, data),
                  SizedBox(height: cardVerticalOffset),
                  Text(
                    'Choose Your Aluminum Wardrobe\nPanels',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF646464),
                      fontSize: data.sp(16).clamp(14.0, 16.0),
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                  SizedBox(height: data.sy(12)),
                  _buildDesignCard(data),
                  SizedBox(height: responsiveNavSpacer),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildFooter(data),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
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
          SizedBox(width: data.sx(19)),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                'Aluminum Panels',
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: const Color(0xFF090909),
                  fontSize: data.sp(28).clamp(22.0, 28.0),
                  fontWeight: FontWeight.w600,
                  height: 24 / 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesignCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: data.sy(431).clamp(420.0, 440.0)),
      padding: EdgeInsets.fromLTRB(
        data.sx(18),
        data.sy(24),
        data.sx(18),
        data.sy(24),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(25)),
        border: Border.all(color: const Color(0xFFD7D7D7)),
      ),
      child: Column(
        children: [
          Text(
            'Select Your Panel Design',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFF1F2937),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: data.sy(16)),
          ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: SizedBox(
              width: data.sx(210),
              child: Column(
                children: [
                  _AutoSlidingImageRow(
                    imageAssets:
                        FabricatorAluminumPanelsDesignPage._galleryRows[0],
                    moveLeft: true,
                    itemHeight: data.sy(35).clamp(33.0, 37.0),
                    itemBorderRadius: data.sr(4),
                    itemGap: data.sx(8),
                  ),
                  SizedBox(height: data.sy(8)),
                  _AutoSlidingImageRow(
                    imageAssets:
                        FabricatorAluminumPanelsDesignPage._galleryRows[1],
                    moveLeft: false,
                    itemHeight: data.sy(35).clamp(33.0, 37.0),
                    itemBorderRadius: data.sr(4),
                    itemGap: data.sx(8),
                  ),
                  SizedBox(height: data.sy(8)),
                  _AutoSlidingImageRow(
                    imageAssets:
                        FabricatorAluminumPanelsDesignPage._galleryRows[2],
                    moveLeft: true,
                    itemHeight: data.sy(35).clamp(33.0, 37.0),
                    itemBorderRadius: data.sr(4),
                    itemGap: data.sx(8),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: data.sy(14)),
          Text(
            'Your Vision, Perfected.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFF1F2937),
              fontSize: data.sp(29).clamp(19.0, 29.0),
              fontWeight: FontWeight.w600,
              height: 1.05,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Text(
            'Discover curated collections\nmade to bring designs from\nconcept to life, Get inspired for\nyour next idea, big or small.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w400,
              height: 20 / 13,
            ),
          ),
          SizedBox(height: data.sy(16)),
          SizedBox(
            width: double.infinity,
            height: data.sy(41).clamp(39.0, 43.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: _isDesignButtonSelected
                    ? AppColors.primaryGrGradient
                    : null,
                color: _isDesignButtonSelected ? null : const Color(0xFF4A5565),
                borderRadius: BorderRadius.circular(data.sr(12)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(data.sr(12)),
                onTap: () => setState(() => _isDesignButtonSelected = true),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Lets get a design for your estimate',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(14).clamp(13.0, 14.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: data.sx(8)),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                      size: data.sr(16).clamp(14.0, 16.0),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(ResponsivePageData data) {
    final totalFooterHeight = data.homeOwnerBottomNavOuterHeight;
    return Container(
      height: totalFooterHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(data.sr(30)),
          topRight: Radius.circular(data.sr(30)),
        ),
        boxShadow: const [BoxShadow(color: Color(0x266E6BE8), blurRadius: 15)],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          data.sx(25),
          0,
          data.sx(12),
          data.pinnedChromeBottomInset,
        ),
        child: Row(
          children: [
            _ProgressStepper(data: data, activeStep: 2),
            const Spacer(),
            SizedBox(
              width: data.sx(155).clamp(140.0, 155.0),
              height: data.sy(46).clamp(42.0, 46.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: _isDesignButtonSelected
                      ? AppColors.primaryGrGradient
                      : null,
                  color: _isDesignButtonSelected
                      ? null
                      : const Color(0xFFAAB2B7),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  onTap: _isDesignButtonSelected
                      ? () => Navigator.of(context).pushNamed(
                          AppRouter.fabricatorInspirationGallery,
                          arguments: <String, dynamic>{
                            'flowKind': 'aluminumPanel',
                            'flowLabel': 'Aluminum Panel',
                            'materialType': 'Aluminum',
                            'panelCount': _panelCount,
                            'selectedPanelIndex': _selectedPanelIndex,
                            'length': _lengthText,
                            'height': _heightText,
                            if (_estimateName.isNotEmpty) 'estimateName': _estimateName,
                            'folderIconId': _folderIconId,
                          },
                        )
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

class _AutoSlidingImageRow extends StatefulWidget {
  const _AutoSlidingImageRow({
    required this.imageAssets,
    required this.moveLeft,
    required this.itemHeight,
    required this.itemBorderRadius,
    required this.itemGap,
  });

  final List<String> imageAssets;
  final bool moveLeft;
  final double itemHeight;
  final double itemBorderRadius;
  final double itemGap;

  @override
  State<_AutoSlidingImageRow> createState() => _AutoSlidingImageRowState();
}

class _AutoSlidingImageRowState extends State<_AutoSlidingImageRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemCount = widget.imageAssets.length;
        final itemWidth =
            (constraints.maxWidth - (widget.itemGap * (itemCount - 1))) /
            itemCount;
        final oneSetWidth =
            (itemWidth * itemCount) + (widget.itemGap * itemCount);
        return SizedBox(
          height: widget.itemHeight,
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final progress = _controller.value;
                final delta = progress * oneSetWidth;
                final offset = widget.moveLeft ? -delta : delta - oneSetWidth;
                return Transform.translate(
                  offset: Offset(offset, 0),
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    minWidth: 0,
                    maxWidth: double.infinity,
                    child: Row(
                      children: [
                        _buildSet(itemWidth),
                        SizedBox(width: widget.itemGap),
                        _buildSet(itemWidth),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildSet(double itemWidth) {
    return Row(
      children: [
        for (int i = 0; i < widget.imageAssets.length; i++) ...[
          SizedBox(
            width: itemWidth,
            height: widget.itemHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.itemBorderRadius),
              child: Image.asset(
                widget.imageAssets[i],
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Container(color: const Color(0xFFD9D9D9)),
              ),
            ),
          ),
          if (i != widget.imageAssets.length - 1)
            SizedBox(width: widget.itemGap),
        ],
      ],
    );
  }
}

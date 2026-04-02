import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerWindowEstimateTypePage extends StatefulWidget {
  const HomeOwnerWindowEstimateTypePage({super.key});

  @override
  State<HomeOwnerWindowEstimateTypePage> createState() =>
      _HomeOwnerWindowEstimateTypePageState();
}

class _HomeOwnerWindowEstimateTypePageState
    extends State<HomeOwnerWindowEstimateTypePage> {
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

  bool _didInit = false;
  String _materialType = 'UPVC';
  List<String> _windowNames = const ['Window 1', 'Window 2', 'Window 3'];
  List<Map<String, dynamic>> _windowEstimatesForFlow = const [];
  int _selectedWindowIndex = 0;
  int? _selectedWindowTypeIndex;
  bool _hasMesh = true;
  int _panelCount = 1;
  bool _isDesignButtonSelected = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;
    for (final row in _galleryRows) {
      for (final imageAsset in row) {
        precacheImage(AssetImage(imageAsset), context);
      }
    }
    final args = RouteArgs.fromContext(context);
    final fromMaterial = RouteArgs.string(args, 'materialType');
    if (fromMaterial != null && fromMaterial.trim().isNotEmpty) {
      _materialType = fromMaterial.trim();
    }
    final estimates = RouteArgs.list(args, 'windowEstimates');
    if (estimates != null) {
      final flowEstimates = <Map<String, dynamic>>[];
      final labels = <String>[];
      for (int i = 0; i < estimates.length; i++) {
        final entry = estimates[i];
        if (entry is Map<String, dynamic>) {
          flowEstimates.add(Map<String, dynamic>.from(entry));
          final raw = (entry['window_name'] ?? '').toString().trim();
          labels.add(raw.isEmpty ? 'Window ${i + 1}' : raw);
        }
      }
      if (labels.isNotEmpty) {
        _windowNames = labels;
        _windowEstimatesForFlow = flowEstimates;
      }
    }
    if (_windowEstimatesForFlow.length < _windowNames.length) {
      final synced = List<Map<String, dynamic>>.from(_windowEstimatesForFlow);
      while (synced.length < _windowNames.length) {
        synced.add(_emptyWindowEstimate());
      }
      _windowEstimatesForFlow = synced;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final footerHeight = data.sy(64).clamp(58.0, 68.0);
        return Stack(
          children: [
            _buildHeroBackground(data),
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                footerHeight + data.sy(24),
              ),
              child: Column(
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(96)),
                  _buildWindowTabs(data),
                  SizedBox(height: data.sy(16)),
                  _buildWindowTypeCard(data),
                  SizedBox(height: data.sy(16)),
                  _buildInspirationCard(data),
                ],
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: _buildFooter(data)),
          ],
        );
      },
    );
  }

  Widget _buildHeroBackground(ResponsivePageData data) {
    final heroImageHeight = data.sy(286).clamp(252.0, 298.0);
    final bottomFadeHeight = data.sy(112).clamp(96.0, 118.0);
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFFF0F5F3))),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: heroImageHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('app_config')
                    .doc('home_owner_categories')
                    .snapshots(),
                builder: (context, snapshot) {
                  final data = snapshot.data?.data();
                  final url = (data?['app_pictures']?['homeowner']
                              ?['window_estimate_header_image']?['imageUrl'])
                          as String? ??
                      '';
                  if (url.trim().isNotEmpty) {
                    return Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Image.asset(
                        'assets/images/home_owner_header_bg.png',
                        fit: BoxFit.cover,
                      ),
                    );
                  }
                  return Image.asset(
                    'assets/images/home_owner_header_bg.png',
                    fit: BoxFit.cover,
                  );
                },
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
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
          left: 0,
          right: 0,
          top: heroImageHeight - bottomFadeHeight,
          height: bottomFadeHeight,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00F0F5F3), Color(0xFFF0F5F3)],
                stops: [0.0, 0.55],
              ),
            ),
          ),
        ),
      ],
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
                border: Border.all(color: Colors.white),
                borderRadius: BorderRadius.circular(data.sr(10)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: data.sr(13).clamp(11.0, 13.0),
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(width: data.sx(19)),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                'Window Estimate',
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: Colors.white,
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

  Widget _buildWindowTabs(ResponsivePageData data) {
    final tabs = <Widget>[
      for (int index = 0; index < _windowNames.length; index++) ...[
        if (index > 0) SizedBox(width: data.sx(12)),
        _buildWindowTab(
          data: data,
          index: index,
          selected: _selectedWindowIndex == index,
        ),
      ],
      SizedBox(width: data.sx(12)),
      _buildAddWindowTab(data),
    ];

    return Center(
      child: SizedBox(
        height: data.sy(90).clamp(84.0, 92.0),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const ClampingScrollPhysics(),
          child: Row(mainAxisSize: MainAxisSize.min, children: tabs),
        ),
      ),
    );
  }

  Widget _buildWindowTab({
    required ResponsivePageData data,
    required int index,
    required bool selected,
  }) {
    final label = _windowNames[index].trim().isEmpty
        ? 'Window ${index + 1}'
        : _windowNames[index].trim();
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: () => _onWindowTabTap(index),
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          decoration: BoxDecoration(
            gradient: selected ? AppColors.primaryGrGradient : null,
            color: selected ? null : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : Colors.white.withValues(alpha: 0.6),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: data.sx(6)),
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF4A5565),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddWindowTab(ResponsivePageData data) {
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: _addWindowFolder,
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: data.sr(20),
                height: data.sr(20),
                decoration: const BoxDecoration(
                  color: Color(0xFFE5E7EB),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.add,
                  size: data.sr(14),
                  color: const Color(0xFF9CA3AF),
                ),
              ),
              SizedBox(height: data.sy(6)),
              Text(
                'Window ${_windowNames.length + 1}',
                style: TextStyle(
                  color: const Color(0xFF4A5565),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onWindowTabTap(int index) {
    setState(() => _selectedWindowIndex = index);
  }

  /// Firestore / admin tags use `window_type:{id}` (see HomeownerCategoryModule).
  static String? _windowTypeIdForIndex(int? index) {
    if (index == null) return null;
    const ids = [
      'sliding_window',
      'open_hinged_window',
      'fixed_window',
    ];
    if (index < 0 || index >= ids.length) return null;
    return ids[index];
  }

  void _addWindowFolder() {
    setState(() {
      final nextIndex = _windowNames.length;
      _windowNames = List<String>.from(_windowNames)
        ..add('Window ${nextIndex + 1}');
      _windowEstimatesForFlow = List<Map<String, dynamic>>.from(
        _windowEstimatesForFlow,
      )..add(_emptyWindowEstimate());
      _selectedWindowIndex = nextIndex;
    });
  }

  Map<String, dynamic> _emptyWindowEstimate() {
    return {
      'window_name': '',
      'width': '0ft',
      'height': '0ft',
      'glazing_index': 0,
      'is_georgian_bar_enabled': true,
      'georgian_bar_design_index': null,
      'frame_width': '60mm',
      'frame_color_index': 0,
      'glass_type': 'Non Tampered',
      'glass_color_index': 0,
      'glass_thickness': '60mm',
    };
  }

  Widget _buildWindowTypeCard(ResponsivePageData data) {
    return _SectionCard(
      data: data,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(data, 'Window type'),
          SizedBox(height: data.sy(16)),
          Row(
            children: [
              Expanded(
                child: _windowTypeTile(
                  data,
                  index: 0,
                  label: HomeOwnerCategoryMap.slidingWindow.label,
                  svgAsset: HomeOwnerCategoryMap.slidingWindow.svgAsset!,
                  icon: Icons.swap_horiz_rounded,
                ),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: _windowTypeTile(
                  data,
                  index: 1,
                  label: HomeOwnerCategoryMap.openHingedWindow.label,
                  svgAsset: HomeOwnerCategoryMap.openHingedWindow.svgAsset!,
                  icon: Icons.door_sliding_outlined,
                ),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: _windowTypeTile(
                  data,
                  index: 2,
                  label: HomeOwnerCategoryMap.fixedWindow.label,
                  svgAsset: HomeOwnerCategoryMap.fixedWindow.svgAsset!,
                  icon: Icons.crop_square_rounded,
                ),
              ),
            ],
          ),
          if (_selectedWindowTypeIndex != null &&
              _selectedWindowTypeIndex != 2) ...[
            SizedBox(height: data.sy(16)),
            Row(
              children: [
                Expanded(child: _heading(data, 'Select Mesh')),
                _YesNoToggle(
                  data: data,
                  value: _hasMesh,
                  onChanged: (v) => setState(() => _hasMesh = v),
                ),
              ],
            ),
          ],
          SizedBox(height: data.sy(16)),
          _heading(data, 'Number of Panels'),
          SizedBox(height: data.sy(12)),
          _subHeading(data, 'Number of Panels'),
          SizedBox(height: data.sy(12)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StepButton(
                data: data,
                label: '-',
                onTap: () => setState(
                  () => _panelCount = (_panelCount - 1).clamp(1, 99),
                ),
              ),
              SizedBox(width: data.sx(16)),
              SizedBox(
                width: data.sx(64).clamp(56.0, 64.0),
                child: Text(
                  '$_panelCount',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF0A0A0A),
                    fontSize: data.sp(30).clamp(24.0, 30.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(width: data.sx(16)),
              _StepButton(
                data: data,
                label: '+',
                onTap: () => setState(
                  () => _panelCount = (_panelCount + 1).clamp(1, 99),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInspirationCard(ResponsivePageData data) {
    return _SectionCard(
      data: data,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(data.sr(16)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(
          data.sx(18),
          data.sy(18),
          data.sx(18),
          data.sy(18),
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(data.sr(10)),
              child: Column(
                children: [
                  _AutoSlidingImageRow(
                    imageUrls: _galleryRows[0],
                    moveLeft: true,
                    itemHeight: data.sy(46).clamp(42.0, 48.0),
                    itemBorderRadius: data.sr(4),
                    itemGap: data.sx(8),
                  ),
                  SizedBox(height: data.sy(8)),
                  _AutoSlidingImageRow(
                    imageUrls: _galleryRows[1],
                    moveLeft: false,
                    itemHeight: data.sy(46).clamp(42.0, 48.0),
                    itemBorderRadius: data.sr(4),
                    itemGap: data.sx(8),
                  ),
                  SizedBox(height: data.sy(8)),
                  _AutoSlidingImageRow(
                    imageUrls: _galleryRows[2],
                    moveLeft: true,
                    itemHeight: data.sy(46).clamp(42.0, 48.0),
                    itemBorderRadius: data.sr(4),
                    itemGap: data.sx(8),
                  ),
                ],
              ),
            ),
            SizedBox(height: data.sy(16)),
            Text(
              'Your Vision, Perfected.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF101828),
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
                  color: _isDesignButtonSelected
                      ? null
                      : const Color(0xFF4A5565),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  onTap: () => setState(() => _isDesignButtonSelected = true),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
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
                              size: data.sr(16),
                              color: Colors.white,
                            ),
                          ],
                        ),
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

  Widget _buildFooter(ResponsivePageData data) {
    final navHeight = data.sy(64).clamp(58.0, 68.0);
    return Container(
      height: navHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(data.sr(16)),
          topRight: Radius.circular(data.sr(16)),
        ),
        boxShadow: const [BoxShadow(color: Color(0x266E6BE8), blurRadius: 15)],
      ),
      padding: EdgeInsets.only(left: data.sx(25), right: data.sx(12)),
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
                color: _isDesignButtonSelected ? null : const Color(0xFFAAB2B7),
                borderRadius: BorderRadius.circular(data.sr(12)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(data.sr(12)),
                onTap: _isDesignButtonSelected
                    ? () => Navigator.of(context).pushNamed(
                        AppRouter.homeOwnerInspirationGallery,
                        arguments: {
                          'windowEstimates': _windowEstimatesForFlow,
                          'materialType': _materialType,
                          'flowKind': 'windowEstimate',
                          'windowTypeId':
                              _windowTypeIdForIndex(_selectedWindowTypeIndex) ??
                              '',
                          'windowPanelCount': _panelCount,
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
    );
  }

  Widget _windowTypeTile(
    ResponsivePageData data, {
    required int index,
    required String label,
    required IconData icon,
    String? svgAsset,
  }) {
    final selected = _selectedWindowTypeIndex == index;
    return InkWell(
      onTap: () => setState(() {
        _selectedWindowTypeIndex = index;
        // Mesh should be preselected only for Sliding/Open Hinged.
        _hasMesh = index != 2;
      }),
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        height: data.sy(85).clamp(80.0, 88.0),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF0F5F3) : Colors.white,
          borderRadius: BorderRadius.circular(data.sr(8)),
          border: Border.all(
            color: selected ? const Color(0xFF4C8F70) : const Color(0xFFD7D7D7),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (svgAsset != null)
              SvgPicture.asset(
                svgAsset,
                width: data.sr(30),
                height: data.sr(24),
                colorFilter: const ColorFilter.mode(
                  Color(0xFF4A5565),
                  BlendMode.srcIn,
                ),
                placeholderBuilder: (_) => Icon(
                  icon,
                  color: const Color(0xFF4A5565),
                  size: data.sr(30),
                ),
              )
            else
              Icon(icon, color: const Color(0xFF4A5565), size: data.sr(30)),
            SizedBox(height: data.sy(4)),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF646464),
                fontSize: data.sp(11).clamp(10.0, 11.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(ResponsivePageData data, String text) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFF4A5565),
        fontSize: data.sp(16).clamp(14.0, 16.0),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _subHeading(ResponsivePageData data, String text) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFF1F1F39),
        fontSize: data.sp(12).clamp(11.0, 12.0),
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.data, required this.child});

  final ResponsivePageData data;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(25)),
        border: Border.all(color: const Color(0xFFD7D7D7)),
      ),
      padding: EdgeInsets.fromLTRB(
        data.sx(21),
        data.sy(28),
        data.sx(21),
        data.sy(28),
      ),
      child: child,
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.data,
    required this.label,
    required this.onTap,
  });

  final ResponsivePageData data;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        width: data.sr(36).clamp(34.0, 36.0),
        height: data.sr(36).clamp(34.0, 36.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(data.sr(8)),
          border: Border.all(color: const Color(0x1A000000)),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: const Color(0xFF0A0A0A),
              fontSize: data.sp(18).clamp(16.0, 18.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _YesNoToggle extends StatelessWidget {
  const _YesNoToggle({
    required this.data,
    required this.value,
    required this.onChanged,
  });

  final ResponsivePageData data;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final width = data.sx(50).clamp(46.0, 52.0);
    final height = data.sy(24).clamp(22.0, 25.0);
    final thumbSize = height - 4;
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(height / 2),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: width,
        height: height,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGrGradient,
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: Stack(
          children: [
            Align(
              alignment: value ? Alignment.centerLeft : Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: data.sx(6)),
                child: Text(
                  value ? 'Yes' : 'No',
                  style: TextStyle(
                    color: const Color(0xFFE5E7EB),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: thumbSize,
                height: thumbSize,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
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
              color: const Color(0xFFD9D9D9),
            ),
          ),
          _FooterDot(active: activeStep >= 1, data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: const Color(0xFFD9D9D9),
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
    required this.imageUrls,
    required this.moveLeft,
    required this.itemHeight,
    required this.itemBorderRadius,
    required this.itemGap,
  });

  final List<String> imageUrls;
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
      duration: const Duration(seconds: 14),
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
        final itemCount = widget.imageUrls.length;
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
        for (int i = 0; i < widget.imageUrls.length; i++) ...[
          SizedBox(
            width: itemWidth,
            height: widget.itemHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.itemBorderRadius),
              child: Image.asset(widget.imageUrls[i], fit: BoxFit.cover),
            ),
          ),
          if (i != widget.imageUrls.length - 1) SizedBox(width: widget.itemGap),
        ],
      ],
    );
  }
}

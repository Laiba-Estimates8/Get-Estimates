import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/aluminum_glass_color_options.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class HomeOwnerAluminumPanelsDetailsPage extends StatefulWidget {
  const HomeOwnerAluminumPanelsDetailsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerAluminumPanelsDetailsPage> createState() =>
      _HomeOwnerAluminumPanelsDetailsPageState();
}

class _HomeOwnerAluminumPanelsDetailsPageState
    extends State<HomeOwnerAluminumPanelsDetailsPage> {
  bool _didInitFromArgs = false;
  int _selectedPanelIndex = 0;
  int _panelCount = 2;
  int _selectedHandleProfileIndex = 0;
  String _selectedGlassType = 'Tampered';
  String _selectedPanelQuality = 'Standard';
  int _glassColorIndex = 0;
  int _panelColorIndex = 0;

  static const _panelColors = [
    _ColorSwatchData(name: 'Brown', color: Color(0xFF6B3E2E)),
    _ColorSwatchData(name: 'Brown', color: Color(0xFF000000)),
    _ColorSwatchData(name: 'Grey', color: Color(0xFFD3D3D3)),
    _ColorSwatchData(name: 'Duck', color: Color(0xFF8CA3B5)),
  ];

  /// Order matches [MaterialPricingDoc.aluminumPanelHandleProfilePkrSqft] indices 0–3.
  static const _handleProfileOptions = [
    'Round Collar',
    'Straight Collar',
    'Straight Collar with Lines',
    'Straight Collar with Grains (Imported)',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitFromArgs) return;
    _didInitFromArgs = true;
    final args = RouteArgs.fromContext(context);
    final count = RouteArgs.intValue(args, 'panelCount');
    final selected = RouteArgs.intValue(args, 'selectedPanelIndex');
    if (count == null || count < 1) return;
    _panelCount = count;
    _selectedPanelIndex = (selected ?? 0).clamp(0, _panelCount - 1).toInt();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: HomeOwnerAluminumPanelsDetailsPage._designWidth,
      designHeight: HomeOwnerAluminumPanelsDetailsPage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final footerHeight = data.sy(64).clamp(58.0, 68.0);
        final totalFooterHeight = footerHeight + data.bottomOffset;
        final heroHeight = data.sy(308).clamp(280.0, 320.0);
        final contentStartAtOverlay = heroHeight * 0.62;
        final topBarTop = data.sy(59);
        final topBarH = data.sy(32).clamp(30.0, 36.0);
        final panelTabsTopSpacer =
            (contentStartAtOverlay - topBarTop - topBarH).clamp(0.0, 9999.0);
        return Stack(
          children: [
            Positioned(left: 0, right: 0, top: 0, child: _buildHero(data)),
            SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: totalFooterHeight + data.sy(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(16),
                      topBarTop,
                      data.sx(16),
                      0,
                    ),
                    child: _buildTopBar(data),
                  ),
                  SizedBox(height: panelTabsTopSpacer),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(21),
                      0,
                      data.sx(22),
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Transform.translate(
                          offset: Offset(0, -data.sy(18)),
                          child: _buildPanelTabs(data),
                        ),
                        Transform.translate(
                          offset: Offset(0, -data.sy(14)),
                          child: _buildDetailsCard(data),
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
              bottom: -data.bottomOffset,
              child: _buildFooter(data),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHero(ResponsivePageData data) {
    return SizedBox(
      height: data.sy(308).clamp(280.0, 320.0),
      width: double.infinity,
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
                          ?['aluminum_panel_header_image']?['imageUrl'])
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
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xFF000000), Color(0x00000000)],
                  stops: [0.0, 1.0],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00F0F5F3), Color(0xFFF0F5F3)],
                  stops: [0.62, 1.0],
                ),
              ),
            ),
          ),
        ],
      ),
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
                'Aluminum Panels',
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: data.sp(28).clamp(22.0, 28.0),
                  height: 24 / 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelTabs(ResponsivePageData data) {
    final tabs = <Widget>[
      for (int i = 0; i < _panelCount; i++) ...[
        if (i > 0) SizedBox(width: data.sx(12)),
        _buildPanelTab(
          data: data,
          label: 'Panel ${i + 1}',
          selected: _selectedPanelIndex == i,
          onTap: () => setState(() => _selectedPanelIndex = i),
        ),
      ],
      SizedBox(width: data.sx(12)),
      _buildAddPanelTab(
        data: data,
        onTap: () => setState(() {
          _panelCount += 1;
          _selectedPanelIndex = _panelCount - 1;
        }),
      ),
    ];

    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        child: Row(mainAxisSize: MainAxisSize.min, children: tabs),
      ),
    );
  }

  Widget _buildPanelTab({
    required ResponsivePageData data,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(14)),
      child: Container(
        width: data.sx(95.3).clamp(90.0, 100.0),
        height: data.sy(90).clamp(84.0, 94.0),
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF4A5565),
                fontWeight: FontWeight.w500,
                fontSize: data.sp(12).clamp(11.0, 12.0),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddPanelTab({
    required ResponsivePageData data,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(14)),
      child: Container(
        width: data.sx(95.3).clamp(90.0, 100.0),
        height: data.sy(90).clamp(84.0, 94.0),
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
              'Panel ${_panelCount + 1}',
              style: TextStyle(
                color: const Color(0xFF4A5565),
                fontWeight: FontWeight.w500,
                fontSize: data.sp(12).clamp(11.0, 12.0),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(16),
        data.sy(24),
        data.sx(16),
        data.sy(22),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(25)),
        border: Border.all(color: const Color(0xFFD7D7D7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(data, 'Handle Profile'),
          SizedBox(height: data.sy(12)),
          for (int i = 0; i < _handleProfileOptions.length; i++) ...[
            if (i > 0) SizedBox(height: data.sy(8)),
            _outlinedOption(
              data,
              _handleProfileOptions[i],
              selected: _selectedHandleProfileIndex == i,
              onTap: () => setState(() => _selectedHandleProfileIndex = i),
            ),
          ],
          SizedBox(height: data.sy(14)),
          _sectionTitle(data, 'Aesthetics'),
          SizedBox(height: data.sy(10)),
          _label(data, 'Glass Color'),
          SizedBox(height: data.sy(8)),
          _glassColorSwatchesWindows6mm(data),
          SizedBox(height: data.sy(12)),
          _label(data, 'Custom Color'),
          SizedBox(height: data.sy(8)),
          _outlinedSmallField(data, ''),
          SizedBox(height: data.sy(14)),
          _sectionTitle(data, 'Glass Profile'),
          SizedBox(height: data.sy(10)),
          _label(data, 'Glass Type'),
          SizedBox(height: data.sy(8)),
          _underlinedDropdown(
            data,
            _selectedGlassType,
            options: const ['Tampered', 'Non Tempered'],
            onChanged: (value) =>
                setState(() => _selectedGlassType = value ?? 'Tampered'),
          ),
          SizedBox(height: data.sy(14)),
          _sectionTitle(data, 'Panel Color'),
          SizedBox(height: data.sy(8)),
          _underlinedDropdown(
            data,
            _selectedPanelQuality,
            options: const ['Standard', 'Premium'],
            onChanged: (value) =>
                setState(() => _selectedPanelQuality = value ?? 'Standard'),
          ),
          SizedBox(height: data.sy(10)),
          _colorSwatches(
            data,
            _panelColors,
            _panelColorIndex,
            (idx) => setState(() => _panelColorIndex = idx),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(ResponsivePageData data, String text) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFF4A5565),
        fontSize: data.sp(30).clamp(16.0, 16.0),
        fontWeight: FontWeight.w500,
        height: 1.2,
      ),
    );
  }

  Widget _label(ResponsivePageData data, String text) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFF1F1F39),
        fontSize: data.sp(12).clamp(11.0, 12.0),
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _outlinedOption(
    ResponsivePageData data,
    String text, {
    required bool selected,
    bool faint = false,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          height: data.sy(49).clamp(46.0, 50.0),
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: selected
                  ? const Color(0xFF4A5565)
                  : (faint ? const Color(0xFFEEEEEE) : const Color(0xFFD7D7D7)),
            ),
            borderRadius: BorderRadius.circular(data.sr(14)),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: data.sx(20)),
              child: Text(
                text,
                style: TextStyle(
                  color: const Color(0xFF646464),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _underlinedDropdown(
    ResponsivePageData data,
    String value, {
    List<String>? options,
    ValueChanged<String?>? onChanged,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(bottom: data.sy(6)),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFD7D7D7))),
      ),
      child: options == null
          ? Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      color: const Color(0xFF646464),
                      fontSize: data.sp(14).clamp(13.0, 14.0),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: const Color(0xFF090909),
                  size: data.sr(18).clamp(16.0, 18.0),
                ),
              ],
            )
          : DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                onChanged: onChanged,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: const Color(0xFF090909),
                  size: data.sr(18).clamp(16.0, 18.0),
                ),
                style: TextStyle(
                  color: const Color(0xFF646464),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w400,
                ),
                items: options
                    .map(
                      (item) => DropdownMenuItem<String>(
                        value: item,
                        child: Text(item),
                      ),
                    )
                    .toList(),
              ),
            ),
    );
  }

  /// Same horizontal swatches + labels as Windows → 6mm glass colors.
  Widget _glassColorSwatchesWindows6mm(ResponsivePageData data) {
    final labels = kAluminumGlassColors6mm;
    final selectedIndex =
        _glassColorIndex.clamp(0, labels.length - 1).toInt();
    final colors = labels.map<Color?>((label) {
      final key = label.trim().toLowerCase();
      if (key.contains('white')) return const Color(0xFFFDFEF9);
      if (key.contains('black')) return const Color(0xFF171717);
      if (key.contains('silver')) return const Color(0xFFC0C0C0);
      if (key.contains('champaign')) return const Color(0xFFF3E5D5);
      if (key.contains('wood')) return null;
      if (key.contains('texture')) return const Color(0xFFB4B4B4);
      if (key.contains('grey')) return const Color(0xFF69737E);
      if (key.contains('blue')) return const Color(0xFF3B82F6);
      if (key.contains('green')) return const Color(0xFF22C55E);
      if (key.contains('brown')) return const Color(0xFFA65E2F);
      if (key.contains('mercury')) return const Color(0xFF9CA3AF);
      return const Color(0xFFC4C4C4);
    }).toList();
    return SizedBox(
      height: data.sy(64).clamp(60.0, 68.0),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        itemCount: labels.length,
        separatorBuilder: (_, _) => SizedBox(width: data.sx(8)),
        itemBuilder: (context, index) {
          final isSelected = selectedIndex == index;
          return InkWell(
            onTap: () => setState(() => _glassColorIndex = index),
            borderRadius: BorderRadius.circular(data.sr(6)),
            child: SizedBox(
              width: data.sx(72).clamp(68.0, 78.0),
              child: Column(
                children: [
                  Container(
                    height: data.sy(40).clamp(36.0, 42.0),
                    decoration: BoxDecoration(
                      color: colors[index],
                      borderRadius: BorderRadius.circular(data.sr(6)),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF1F1F39)
                            : const Color(0xFFD7D7D7),
                      ),
                      boxShadow: isSelected
                          ? const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                  ),
                  SizedBox(height: data.sy(2)),
                  Text(
                    labels[index],
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: data.sp(10).clamp(9.0, 10.0),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _outlinedSmallField(ResponsivePageData data, String hintText) {
    return SizedBox(
      height: data.sy(49).clamp(46.0, 50.0),
      width: double.infinity,
      child: TextField(
        decoration: InputDecoration(
          hintText: hintText.isEmpty ? null : hintText,
          hintStyle: TextStyle(
            color: const Color(0xFF646464),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w600,
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: data.sx(20)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(data.sr(14)),
            borderSide: const BorderSide(color: Color(0xFF4A5565)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(data.sr(14)),
            borderSide: const BorderSide(color: Color(0xFF4A5565)),
          ),
        ),
        style: TextStyle(
          color: const Color(0xFF1F1F39),
          fontSize: data.sp(12).clamp(11.0, 12.0),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _colorSwatches(
    ResponsivePageData data,
    List<_ColorSwatchData> items,
    int selectedIndex,
    ValueChanged<int> onChanged,
  ) {
    return Row(
      children: List.generate(items.length, (index) {
        final item = items[index];
        final selected = index == selectedIndex;
        return Padding(
          padding: EdgeInsets.only(
            right: index == items.length - 1 ? 0 : data.sx(10),
          ),
          child: InkWell(
            onTap: () => onChanged(index),
            borderRadius: BorderRadius.circular(data.sr(6)),
            child: Column(
              children: [
                Container(
                  width: data.sx(55).clamp(50.0, 58.0),
                  height: data.sy(40).clamp(36.0, 42.0),
                  decoration: BoxDecoration(
                    color: item.color,
                    borderRadius: BorderRadius.circular(data.sr(6)),
                    border: Border.all(
                      color: selected ? Colors.black : Colors.transparent,
                      width: 1.1,
                    ),
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  item.name,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildFooter(ResponsivePageData data) {
    final navHeight = data.sy(64).clamp(58.0, 68.0);
    final totalFooterHeight = navHeight + data.bottomOffset;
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
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(AppRouter.homeOwnerAluminumPanelsDesign),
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

class _ColorSwatchData {
  const _ColorSwatchData({required this.name, required this.color});

  final String name;
  final Color color;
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
              color: const Color(0xFFD9D9D9),
            ),
          ),
          _FooterDot(active: activeStep >= 2, data: data),
        ],
      ),
    );
  }
}

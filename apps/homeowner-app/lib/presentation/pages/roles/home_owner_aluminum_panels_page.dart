import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/presentation/widgets/feet_text_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HomeOwnerAluminumPanelsPage extends StatefulWidget {
  const HomeOwnerAluminumPanelsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerAluminumPanelsPage> createState() =>
      _HomeOwnerAluminumPanelsPageState();
}

class _HomeOwnerAluminumPanelsPageState
    extends State<HomeOwnerAluminumPanelsPage> {
  final TextEditingController _lengthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _estimateNameController = TextEditingController();
  final FocusNode _lengthFocusNode = FocusNode();
  final FocusNode _heightFocusNode = FocusNode();

  int _selectedPanelIndex = 0;
  int _panelCount = 1;
  IconData _selectedFolderIcon = Icons.folder_rounded;
  final GlobalKey _folderIconButtonKey = GlobalKey();
  static const List<IconData> _folderIconOptions = [
    Icons.folder_rounded,
    Icons.folder_open_rounded,
    Icons.delete_rounded,
    Icons.apps_rounded,
  ];

  void _increasePanelCount({bool selectNewPanel = false}) {
    setState(() {
      _panelCount += 1;
      if (selectNewPanel) {
        _selectedPanelIndex = _panelCount - 1;
      }
    });
  }

  void _decreasePanelCount() {
    if (_panelCount <= 1) return;
    setState(() {
      _panelCount -= 1;
      if (_selectedPanelIndex >= _panelCount) {
        _selectedPanelIndex = _panelCount - 1;
      }
    });
  }

  void _onDimensionOrNameChanged() {
    if (mounted) setState(() {});
  }

  /// True when the text parses to a strictly positive length in feet (e.g. `6ft`, `3.5ft`).
  static bool _hasPositiveFeetMeasurement(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return false;
    final noUnit = t
        .toLowerCase()
        .replaceAll(FeetTextInputFormatter.unit, '')
        .trim();
    final digits = noUnit.replaceAll(RegExp(r'[^0-9.]'), '');
    if (digits.isEmpty) return false;
    final v = double.tryParse(digits) ?? 0;
    return v > 0;
  }

  bool get _canProceedToDetails {
    if (_panelCount < 1) return false;
    if (!_hasPositiveFeetMeasurement(_lengthController.text)) return false;
    if (!_hasPositiveFeetMeasurement(_heightController.text)) return false;
    if (_estimateNameController.text.trim().isEmpty) return false;
    return true;
  }

  @override
  void initState() {
    super.initState();
    _lengthController.addListener(_onDimensionOrNameChanged);
    _heightController.addListener(_onDimensionOrNameChanged);
    _estimateNameController.addListener(_onDimensionOrNameChanged);
    void selectNumeric(TextEditingController c) {
      final text = c.text;
      final end = text.toLowerCase().endsWith(FeetTextInputFormatter.unit)
          ? text.length - FeetTextInputFormatter.unit.length
          : text.length;
      c.selection = TextSelection(
        baseOffset: 0,
        extentOffset: end.clamp(0, text.length),
      );
    }

    _lengthFocusNode.addListener(() {
      if (_lengthFocusNode.hasFocus) selectNumeric(_lengthController);
    });
    _heightFocusNode.addListener(() {
      if (_heightFocusNode.hasFocus) selectNumeric(_heightController);
    });
  }

  @override
  void dispose() {
    _lengthController.removeListener(_onDimensionOrNameChanged);
    _heightController.removeListener(_onDimensionOrNameChanged);
    _estimateNameController.removeListener(_onDimensionOrNameChanged);
    _lengthController.dispose();
    _heightController.dispose();
    _estimateNameController.dispose();
    _lengthFocusNode.dispose();
    _heightFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: HomeOwnerAluminumPanelsPage._designWidth,
      designHeight: HomeOwnerAluminumPanelsPage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final totalFooterHeight = data.homeOwnerBottomNavOuterHeight;
        final heroHeight = data.sy(308).clamp(280.0, 320.0);
        final contentStartAtOverlay = heroHeight * 0.62;
        final topBarTop = data.sy(59);
        final topBarH = data.sy(32).clamp(30.0, 36.0);
        final panelTabsTopSpacer = (contentStartAtOverlay - topBarTop - topBarH)
            .clamp(0.0, 9999.0);
        final responsiveNavSpacer = (data.height * 0.24).clamp(130.0, 210.0);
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
            Positioned(left: 0, right: 0, top: 0, child: _buildHero(data)),
            SingleChildScrollView(
              padding: EdgeInsets.only(bottom: totalFooterHeight + data.sy(20)),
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
                          offset: Offset(0, -data.sy(10)),
                          child: _buildDimensionsCard(data),
                        ),
                        if (_selectedPanelIndex == 0) ...[
                          SizedBox(height: data.sy(8)),
                          _buildEstimateNameSection(data),
                        ],
                      ],
                    ),
                  ),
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

  Widget _buildHero(ResponsivePageData data) {
    final heroHeight = data.sy(308).clamp(280.0, 320.0);
    return SizedBox(
      height: heroHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0xFFF0F5F3))),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: heroHeight * 0.38,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00F0F5F3), Color(0xFFF0F5F3)],
                  stops: [0.0, 1.0],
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
        onTap: () => _increasePanelCount(selectNewPanel: true),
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
              color: Color(0x10000000),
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
              color: Color(0x10000000),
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

  Widget _buildDimensionsCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(21),
        data.sy(28),
        data.sx(21),
        data.sy(28),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Number of Panels',
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(16)),
          Text(
            'Number of Panels',
            style: TextStyle(
              color: const Color(0xFF1F1F39),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: data.sy(10)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildStepButton(
                data: data,
                icon: Icons.remove,
                onTap: _decreasePanelCount,
              ),
              SizedBox(width: data.sx(24)),
              Text(
                '$_panelCount',
                style: TextStyle(
                  color: const Color(0xFF0A0A0A),
                  fontSize: data.sp(30).clamp(24.0, 30.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(width: data.sx(24)),
              _buildStepButton(
                data: data,
                icon: Icons.add,
                onTap: _increasePanelCount,
              ),
            ],
          ),
          SizedBox(height: data.sy(18)),
          Text(
            'Panels Dimensions',
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(12)),
          _buildLabeledField(
            data: data,
            label: 'Length',
            controller: _lengthController,
            hintText: 'e.g. 6ft',
          ),
          SizedBox(height: data.sy(12)),
          _buildLabeledField(
            data: data,
            label: 'Height',
            controller: _heightController,
            hintText: 'e.g. 7ft',
          ),
        ],
      ),
    );
  }

  Widget _buildStepButton({
    required ResponsivePageData data,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        width: data.sr(36).clamp(34.0, 36.0),
        height: data.sr(36).clamp(34.0, 36.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(data.sr(8)),
          border: Border.all(color: const Color(0xFFD7D7D7)),
        ),
        child: Icon(
          icon,
          color: const Color(0xFF0A0A0A),
          size: data.sr(16).clamp(14.0, 16.0),
        ),
      ),
    );
  }

  Widget _buildEstimateNameSection(ResponsivePageData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Estimate Name',
          style: TextStyle(
            color: const Color(0xFF1F1F39),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        SizedBox(height: data.sy(8)),
        Container(
          height: data.sy(49).clamp(46.0, 50.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(color: const Color(0xFFD7D7D7)),
          ),
          child: Row(
            children: [
              SizedBox(width: data.sx(5)),
              _buildFolderIconPicker(data),
              SizedBox(width: data.sx(8)),
              Expanded(
                child: TextField(
                  controller: _estimateNameController,
                  decoration: InputDecoration(
                    hintText: 'Enter name..',
                    hintStyle: TextStyle(
                      color: const Color(0xFF646464),
                      fontSize: data.sp(14).clamp(13.0, 14.0),
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  style: TextStyle(
                    color: const Color(0xFF646464),
                    fontSize: data.sp(14).clamp(13.0, 14.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showFolderIconMenu(ResponsivePageData data) async {
    final buttonContext = _folderIconButtonKey.currentContext;
    if (buttonContext == null) return;

    final buttonRenderObject = buttonContext.findRenderObject();
    final overlayRenderObject = Overlay.of(context).context.findRenderObject();
    if (buttonRenderObject is! RenderBox || overlayRenderObject is! RenderBox) {
      return;
    }
    final buttonRenderBox = buttonRenderObject;
    final overlayRenderBox = overlayRenderObject;

    final buttonOffset = buttonRenderBox.localToGlobal(
      Offset.zero,
      ancestor: overlayRenderBox,
    );
    final buttonRect = buttonOffset & buttonRenderBox.size;

    final menuWidth = data.sx(96).clamp(88.0, 108.0);
    final menuHeight = data.sy(120).clamp(110.0, 132.0);
    final menuGap = data.sy(8).clamp(6.0, 10.0);
    final overlayWidth = overlayRenderBox.size.width;
    final menuLeft = buttonRect.left.clamp(
      data.sx(8),
      (overlayWidth - menuWidth - data.sx(8)).clamp(data.sx(8), overlayWidth),
    );
    final preferredTop = buttonRect.top - menuHeight - menuGap;
    final menuTop = preferredTop < data.sy(8)
        ? buttonRect.bottom + menuGap
        : preferredTop;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Folder Icon Picker',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(dialogContext).pop(),
                  child: const SizedBox.expand(),
                ),
              ),
              Positioned(
                left: menuLeft,
                top: menuTop,
                child: FadeTransition(
                  opacity: curved,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.08),
                      end: Offset.zero,
                    ).animate(curved),
                    child: Material(
                      color: Colors.transparent,
                      child: Container(
                        width: menuWidth,
                        height: menuHeight,
                        padding: EdgeInsets.all(data.sx(10)),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(data.sr(12)),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x22000000),
                              blurRadius: 12,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _folderIconOptions.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: data.sx(6),
                                mainAxisSpacing: data.sy(6),
                              ),
                          itemBuilder: (context, index) {
                            final icon = _folderIconOptions[index];
                            final selected = icon == _selectedFolderIcon;
                            return InkWell(
                              borderRadius: BorderRadius.circular(data.sr(8)),
                              onTap: () {
                                setState(() => _selectedFolderIcon = icon);
                                Navigator.of(dialogContext).pop();
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFFE8EEEB)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(
                                    data.sr(8),
                                  ),
                                ),
                                child: Icon(
                                  icon,
                                  size: data.sr(20),
                                  color: const Color(0xFF4C8F70),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFolderIconPicker(ResponsivePageData data) {
    final buttonSize = data.sr(40).clamp(36.0, 40.0);
    return InkWell(
      key: _folderIconButtonKey,
      borderRadius: BorderRadius.circular(data.sr(10)),
      onTap: () => _showFolderIconMenu(data),
      child: Container(
        width: buttonSize,
        height: buttonSize,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F5F3),
          borderRadius: BorderRadius.circular(data.sr(10)),
        ),
        child: Icon(
          _selectedFolderIcon,
          color: const Color(0xFF4C8F70),
          size: data.sr(24),
        ),
      ),
    );
  }

  Widget _buildLabeledField({
    required ResponsivePageData data,
    required String label,
    required TextEditingController controller,
    String? hintText,
  }) {
    final focusNode = controller == _lengthController
        ? _lengthFocusNode
        : controller == _heightController
        ? _heightFocusNode
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF1F1F39),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        SizedBox(height: data.sy(8)),
        SizedBox(
          height: data.sy(49).clamp(46.0, 50.0),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: <TextInputFormatter>[
              FeetTextInputFormatter(allowEmpty: true),
            ],
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: const Color(0xFF9CA3AF),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: data.sx(23)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(data.sr(14)),
                borderSide: const BorderSide(color: Color(0xFFD7D7D7)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(data.sr(14)),
                borderSide: const BorderSide(color: Color(0xFFD7D7D7)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(data.sr(14)),
                borderSide: const BorderSide(color: Color(0xFF4C8F70)),
              ),
            ),
            style: TextStyle(
              color: const Color(0xFF646464),
              fontSize: data.sp(14).clamp(13.0, 14.0),
              fontWeight: FontWeight.w400,
              height: 1.7,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(ResponsivePageData data) {
    final totalFooterHeight = data.homeOwnerBottomNavOuterHeight;
    final canProceed = _canProceedToDetails;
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
            _ProgressStepper(data: data, activeStep: 0),
            const Spacer(),
            SizedBox(
              width: data.sx(155).clamp(140.0, 155.0),
              height: data.sy(46).clamp(42.0, 46.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: canProceed ? AppColors.primaryGrGradient : null,
                  color: canProceed ? null : const Color(0xFFAAB2B7),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  onTap: canProceed
                      ? () => Navigator.of(context).pushNamed(
                            AppRouter.homeOwnerAluminumPanelsDetails,
                            arguments: <String, dynamic>{
                              'panelCount': _panelCount,
                              'selectedPanelIndex': _selectedPanelIndex,
                              'length': _lengthController.text.trim(),
                              'height': _heightController.text.trim(),
                              'estimateName':
                                  _estimateNameController.text.trim(),
                              'folderIconCodePoint':
                                  _selectedFolderIcon.codePoint,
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

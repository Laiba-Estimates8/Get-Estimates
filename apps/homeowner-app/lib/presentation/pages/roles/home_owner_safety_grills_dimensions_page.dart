import 'dart:ui';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/presentation/widgets/feet_text_input.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HomeOwnerSafetyGrillsDimensionsPage extends StatefulWidget {
  const HomeOwnerSafetyGrillsDimensionsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerSafetyGrillsDimensionsPage> createState() =>
      _HomeOwnerSafetyGrillsDimensionsPageState();
}

class _HomeOwnerSafetyGrillsDimensionsPageState
    extends State<HomeOwnerSafetyGrillsDimensionsPage> {
  IconData _selectedFolderIcon = Icons.folder_rounded;
  final GlobalKey _folderIconButtonKey = GlobalKey();
  static const List<IconData> _folderIconOptions = [
    Icons.folder_rounded,
    Icons.folder_open_rounded,
    Icons.delete_rounded,
    Icons.apps_rounded,
  ];

  final TextEditingController _estimateNameController = TextEditingController();
  final TextEditingController _lengthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final FocusNode _lengthFocusNode = FocusNode();
  final FocusNode _heightFocusNode = FocusNode();
  final TextEditingController _consultationNoteController =
      TextEditingController();
  static const List<String> _pillarOptions = [
    'With MS Pillar',
    'Without MS Pillar',
  ];
  String? _selectedPillarOption;
  late final TapGestureRecognizer _reachTeamRecognizer;
  bool _routePrefillApplied = false;

  String _lengthTextWithFtUnit(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '0ft';
    if (t.toLowerCase().endsWith(FeetTextInputFormatter.unit)) return t;
    return '${t}ft';
  }

  @override
  void initState() {
    super.initState();
    _lengthController.text = '0ft';
    _heightController.text = '0ft';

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
    _lengthController.addListener(_onDimensionsFormChanged);
    _heightController.addListener(_onDimensionsFormChanged);
    _estimateNameController.addListener(_onDimensionsFormChanged);
    _reachTeamRecognizer = TapGestureRecognizer()
      ..onTap = () {
        final data = _pageData;
        if (data == null) return;
        _showConsultationPopup(data);
      };
  }

  @override
  void dispose() {
    _lengthController.removeListener(_onDimensionsFormChanged);
    _heightController.removeListener(_onDimensionsFormChanged);
    _estimateNameController.removeListener(_onDimensionsFormChanged);
    _estimateNameController.dispose();
    _lengthController.dispose();
    _heightController.dispose();
    _consultationNoteController.dispose();
    _lengthFocusNode.dispose();
    _heightFocusNode.dispose();
    _reachTeamRecognizer.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routePrefillApplied) return;
    _routePrefillApplied = true;
    final args = RouteArgs.fromContext(context);
    var didPrefill = false;
    final nameP = RouteArgs.string(args, 'prefillEstimateName');
    if (nameP != null && nameP.trim().isNotEmpty) {
      _estimateNameController.text = nameP.trim();
      didPrefill = true;
    }
    final lenP = RouteArgs.string(args, 'prefillLength');
    if (lenP != null && lenP.trim().isNotEmpty) {
      _lengthController.text = _lengthTextWithFtUnit(lenP);
      didPrefill = true;
    }
    final hP = RouteArgs.string(args, 'prefillHeight');
    if (hP != null && hP.trim().isNotEmpty) {
      _heightController.text = _lengthTextWithFtUnit(hP);
      didPrefill = true;
    }
    final pillar = RouteArgs.string(args, 'prefillPillarOption');
    if (pillar != null && _pillarOptions.contains(pillar)) {
      _selectedPillarOption = pillar;
      didPrefill = true;
    }
    final iconCp = RouteArgs.intValue(args, 'prefillFolderIconCodePoint');
    if (iconCp != null) {
      _selectedFolderIcon =
          IconData(iconCp, fontFamily: 'MaterialIcons');
      didPrefill = true;
    }
    if (didPrefill && mounted) setState(() {});
  }

  ResponsivePageData? _pageData;

  void _onDimensionsFormChanged() {
    if (mounted) setState(() {});
  }

  static double _parseFeetNumeric(String raw) {
    final normalized = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(normalized) ?? 0;
  }

  /// Width/length and height must be greater than 0; name non-empty; main gate needs pillar.
  bool _canProceedNext(bool isMainGateFlow) {
    if (_parseFeetNumeric(_lengthController.text) <= 0) return false;
    if (_parseFeetNumeric(_heightController.text) <= 0) return false;
    if (_estimateNameController.text.trim().isEmpty) return false;
    if (isMainGateFlow && _selectedPillarOption == null) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
    final isMainGateFlow = flowKind == 'mainGate';
    final flowLabel = RouteArgs.string(args, 'flowLabel') ?? 'Safety Grills';
    final dimensionsTitle = 'Enter $flowLabel Dimensions';

    return ResponsivePage(
      designWidth: HomeOwnerSafetyGrillsDimensionsPage._designWidth,
      designHeight: HomeOwnerSafetyGrillsDimensionsPage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        _pageData = data;
        final footerHeight = data.sy(64).clamp(58.0, 68.0);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                footerHeight + data.sy(16),
              ),
              child: Column(
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(37)),
                  Text(
                    flowLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(40).clamp(28.0, 40.0),
                      shadows: const [
                        Shadow(
                          color: Color(0x40000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: data.sy(37)),
                  Text(
                    dimensionsTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF646464),
                      fontWeight: FontWeight.w500,
                      fontSize: data.sp(16).clamp(14.0, 16.0),
                      shadows: const [
                        Shadow(
                          color: Color(0x30000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: data.sy(37)),
                  _buildDimensionsCard(
                    data,
                    dimensionsTitle,
                    isMainGateFlow: isMainGateFlow,
                  ),
                  SizedBox(height: data.sy(14)),
                  _buildEstimateNameSection(data),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: -data.bottomOffset,
              child: _buildFooter(data, args, isMainGateFlow),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(ResponsivePageData data) {
    return SizedBox(
      width: double.infinity,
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

  Widget _buildDimensionsCard(
    ResponsivePageData data,
    String dimensionsTitle, {
    required bool isMainGateFlow,
  }) {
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
            dimensionsTitle,
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
          SizedBox(height: data.sy(16)),
          _buildLabeledField(
            data: data,
            label: isMainGateFlow ? 'Width' : 'Length',
            controller: _lengthController,
          ),
          SizedBox(height: data.sy(12)),
          _buildLabeledField(
            data: data,
            label: 'Height',
            controller: _heightController,
          ),
          if (isMainGateFlow) ...[
            SizedBox(height: data.sy(12)),
            _buildMainGateDropdownPlaceholder(data),
          ],
          SizedBox(height: data.sy(18)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(12),
              vertical: data.sy(8),
            ),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGrGradient,
              borderRadius: BorderRadius.circular(data.sr(12)),
            ),
            child: RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(10).clamp(9.0, 10.0),
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                ),
                children: [
                  const TextSpan(
                    text:
                        '* Note: For accurate dimensions please contact your architect or ',
                  ),
                  TextSpan(
                    text: 'reach our team',
                    recognizer: _reachTeamRecognizer,
                    style: const TextStyle(
                      decoration: TextDecoration.underline,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(text: '*'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainGateDropdownPlaceholder(ResponsivePageData data) {
    // Matches `home_owner_aluminum_panels_details_page` underlined dropdown theme.
    final dropdownTheme = Theme.of(context).copyWith(
      canvasColor: Colors.white,
      highlightColor: const Color(0xFFEFF4F1),
      splashColor: Colors.transparent,
      hoverColor: const Color(0xFFF5F7F6),
      focusColor: const Color(0xFFEFF4F1),
    );
    final fieldStyle = TextStyle(
      color: const Color(0xFF646464),
      fontSize: data.sp(14).clamp(13.0, 14.0),
      fontWeight: FontWeight.w400,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pillar Option',
          style: TextStyle(
            color: const Color(0xFF252B42),
            fontSize: data.sp(16).clamp(14.0, 16.0),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: data.sy(8)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: data.sx(6)),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.only(bottom: data.sy(6)),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFD7D7D7)),
              ),
            ),
            child: Theme(
              data: dropdownTheme,
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedPillarOption,
                  hint: Text(
                    'Select pillar option',
                    style: fieldStyle.copyWith(
                      color: const Color(0xFF9CA3AF),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF090909),
                    size: data.sr(18).clamp(16.0, 18.0),
                  ),
                  style: fieldStyle,
                  dropdownColor: Colors.white,
                  items: _pillarOptions
                      .map(
                        (option) => DropdownMenuItem<String>(
                          value: option,
                          child: Text(option),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() => _selectedPillarOption = value);
                  },
                ),
              ),
            ),
          ),
        ),
      ],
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
          ),
        ),
        SizedBox(height: data.sy(8)),
        Container(
          height: data.sy(49).clamp(46.0, 50.0),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(color: const Color(0xFFD7D7D7)),
          ),
          child: Row(
            children: [
              SizedBox(width: data.sx(8)),
              _buildFolderIconPicker(data),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: TextField(
                  controller: _estimateNameController,
                  decoration: const InputDecoration(
                    hintText: 'Enter name..',
                    hintStyle: TextStyle(
                      color: Color(0xFF646464),
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                  style: TextStyle(
                    color: const Color(0xFF1F1F39),
                    fontSize: data.sp(14).clamp(13.0, 14.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              SizedBox(width: data.sx(10)),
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
    final buttonSize = data.sr(32).clamp(30.0, 32.0);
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
          size: data.sr(20).clamp(18.0, 20.0),
        ),
      ),
    );
  }

  void _showConsultationPopup(ResponsivePageData data) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Consultation',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                    child: Container(color: const Color(0x8C404040)),
                  ),
                ),
              ),
              Center(
                child: GestureDetector(
                  onTap: () {},
                  child: Container(
                    width: data.sx(320).clamp(300.0, 340.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(data.sr(25)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 15,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.fromLTRB(
                            data.sx(24),
                            data.sy(18),
                            data.sx(20),
                            data.sy(16),
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: const Color(0xFFE5E5E5),
                                width: data.sx(1.3).clamp(1.0, 1.4),
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Request Consultation',
                                  style: TextStyle(
                                    color: const Color(0xFF4A5565),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(18).clamp(16.0, 18.0),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => Navigator.of(context).pop(),
                                borderRadius: BorderRadius.circular(
                                  data.sr(10),
                                ),
                                child: Padding(
                                  padding: EdgeInsets.all(data.sx(2)),
                                  child: Icon(
                                    Icons.close_rounded,
                                    color: const Color(0xFF646464),
                                    size: data.sr(22).clamp(20.0, 22.0),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            data.sx(24),
                            data.sy(20),
                            data.sx(24),
                            data.sy(24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Container(
                                  width: data.sr(60).clamp(56.0, 60.0),
                                  height: data.sr(60).clamp(56.0, 60.0),
                                  decoration: BoxDecoration(
                                    gradient: AppColors.primaryGrGradient,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.call_outlined,
                                    color: Colors.white,
                                    size: data.sr(30).clamp(26.0, 30.0),
                                  ),
                                ),
                              ),
                              SizedBox(height: data.sy(16)),
                              Center(
                                child: Text(
                                  'We Will Call You For Assistance',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: const Color(0xFF646464),
                                    fontWeight: FontWeight.w500,
                                    fontSize: data.sp(14).clamp(13.0, 14.0),
                                  ),
                                ),
                              ),
                              SizedBox(height: data.sy(16)),
                              Text(
                                'Note:',
                                style: TextStyle(
                                  color: const Color(0xFF1F1F39),
                                  fontWeight: FontWeight.w600,
                                  fontSize: data.sp(12).clamp(11.0, 12.0),
                                ),
                              ),
                              SizedBox(height: data.sy(8)),
                              SizedBox(
                                height: data.sy(98).clamp(90.0, 102.0),
                                child: TextField(
                                  controller: _consultationNoteController,
                                  maxLines: null,
                                  expands: true,
                                  style: TextStyle(
                                    color: const Color(0xFF7A8391),
                                    fontWeight: FontWeight.w500,
                                    fontSize: data.sp(12).clamp(11.0, 12.0),
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'hi',
                                    hintStyle: TextStyle(
                                      color: const Color(0xFF7A8391),
                                      fontWeight: FontWeight.w500,
                                      fontSize: data.sp(12).clamp(11.0, 12.0),
                                    ),
                                    contentPadding: EdgeInsets.fromLTRB(
                                      data.sx(18),
                                      data.sy(14),
                                      data.sx(18),
                                      data.sy(14),
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        data.sr(16),
                                      ),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF4A5565),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        data.sr(16),
                                      ),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF4A5565),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        data.sr(16),
                                      ),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF4A5565),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: data.sy(18)),
                              SizedBox(
                                width: double.infinity,
                                height: data.sy(48).clamp(44.0, 48.0),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: AppColors.primaryGrGradient,
                                    borderRadius: BorderRadius.circular(
                                      data.sr(12),
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      data.sr(12),
                                    ),
                                    onTap: () => Navigator.of(context).pop(),
                                    child: Center(
                                      child: Text(
                                        'Submit Request',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: data
                                              .sp(14)
                                              .clamp(13.0, 14.0),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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

  Widget _buildLabeledField({
    required ResponsivePageData data,
    required String label,
    required TextEditingController controller,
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
            inputFormatters: const <TextInputFormatter>[
              FeetTextInputFormatter(),
            ],
            decoration: InputDecoration(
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

  Widget _buildFooter(
    ResponsivePageData data,
    Map<String, dynamic> args,
    bool isMainGateFlow,
  ) {
    final navHeight = data.sy(64).clamp(58.0, 68.0);
    final totalFooterHeight = navHeight + data.bottomOffset;
    final canProceed = _canProceedNext(isMainGateFlow);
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
            _StepperWithLabel(data: data),
            const Spacer(),
            SizedBox(
              width: data.sx(155).clamp(140.0, 155.0),
              height: data.sy(46).clamp(42.0, 46.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient:
                      canProceed ? AppColors.primaryGrGradient : null,
                  color: canProceed ? null : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  onTap: canProceed
                      ? () {
                          final flowKind =
                              RouteArgs.string(args, 'flowKind') ??
                                  'safetyGrills';
                          final isMainGate = flowKind == 'mainGate';
                          final productId = RouteArgs.string(args, 'productId');
                          final existingDesignId = RouteArgs.string(
                            args,
                            'existingEstimateDesignId',
                          )?.trim();
                          final nextArgs = <String, dynamic>{
                            'estimateName':
                                _estimateNameController.text.trim(),
                            'length': _lengthController.text.trim(),
                            'height': _heightController.text.trim(),
                            if (_selectedPillarOption != null)
                              'pillarOption': _selectedPillarOption,
                            'previewImageAsset': RouteArgs.string(
                              args,
                              'previewImageAsset',
                            ),
                            'flowLabel': RouteArgs.string(args, 'flowLabel'),
                            'folderIconCodePoint':
                                _selectedFolderIcon.codePoint,
                            if (productId != null && productId.isNotEmpty)
                              'productId': productId,
                            if (args['materialPricePerSqft'] != null)
                              'materialPricePerSqft':
                                  args['materialPricePerSqft'],
                          };
                          if (existingDesignId != null &&
                              existingDesignId.isNotEmpty) {
                            nextArgs['estimateDesignId'] = existingDesignId;
                          } else {
                            nextArgs['estimateSessionId'] =
                                DateTime.now().millisecondsSinceEpoch;
                          }
                          Navigator.of(context).pushNamed(
                            isMainGate
                                ? AppRouter.homeOwnerMainGateEstimate
                                : AppRouter.homeOwnerSafetyGrillsEstimate,
                            arguments: nextArgs,
                          );
                        }
                      : null,
                  child: Center(
                    child: Text(
                      'Next',
                      style: TextStyle(
                        color: canProceed
                            ? Colors.white
                            : const Color(0xFF9CA3AF),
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

class _StepperWithLabel extends StatelessWidget {
  const _StepperWithLabel({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: data.sx(117).clamp(110.0, 117.0),
      child: Row(
        children: [
          _FooterDot(data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: AppColors.primaryGrStart,
            ),
          ),
          _FooterDot(data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: AppColors.primaryGrStart,
            ),
          ),
          _FooterDot(data: data),
        ],
      ),
    );
  }
}

class _FooterDot extends StatelessWidget {
  const _FooterDot({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: data.sr(10),
      height: data.sr(10),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primaryGrStart,
      ),
    );
  }
}

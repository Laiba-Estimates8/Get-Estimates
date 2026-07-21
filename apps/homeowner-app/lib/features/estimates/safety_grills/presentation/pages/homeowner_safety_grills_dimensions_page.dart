import 'dart:ui';

import 'package:app/app/router/app_router.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/presentation/support/estimate_draft_support.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:app/features/estimates/shared/presentation/widgets/estimate_folder_icon_anchor_menu.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_progress_chrome_footer.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_next_button.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_progress_stepper.dart';
import 'package:app/shared/presentation/feet_inches_converter.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/presentation/feet_text_input_formatter.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Hero title and estimate type line: "Railings" / "Safety Grills" from
/// [railingsGrillsLine]; main gate uses [flowLabel].
String _dimensionsFlowDisplayLabel(Map<String, dynamic> args) {
  final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
  if (flowKind == 'mainGate') {
    return RouteArgs.string(args, 'flowLabel') ?? 'Main Gate';
  }
  if (flowKind == 'entranceDoor') {
    return RouteArgs.string(args, 'flowLabel') ?? 'Entrance Door';
  }
  if (flowKind == 'roomDoor') {
    return RouteArgs.string(args, 'flowLabel') ?? 'Room Door';
  }
  if (flowKind == 'ceilings') {
    final room = RouteArgs.string(args, 'flowLabel')?.trim() ?? '';
    return room.isNotEmpty ? '$room · Ceilings' : 'Ceilings';
  }
  final line = RouteArgs.string(args, 'railingsGrillsLine')?.trim() ?? '';
  if (line == 'railings') return 'Railings';
  if (line == 'safety_grills') return 'Safety Grills';
  final fromRoute = RouteArgs.string(args, 'flowLabel')?.trim() ?? '';
  if (fromRoute.isNotEmpty) return fromRoute;
  return 'Railings & Grills';
}

/// Linear dimensions (length × height / width) for railings, main gate, and ceilings.
///
/// Ceilings uses `AppRouter.homeOwnerCeilingsDimensions` and passes `flowKind: 'ceilings'`
/// (see `home_owner_ceilings_dimensions_page.dart`).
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
  String _selectedFolderIconId = EstimateFolderIcons.defaultId;
  final GlobalKey _folderIconButtonKey = GlobalKey();

  final TextEditingController _estimateNameController = TextEditingController();
  final TextEditingController _lengthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _lengthFeetController = TextEditingController();
  final TextEditingController _lengthInchesController = TextEditingController();
  final TextEditingController _heightFeetController = TextEditingController();
  final TextEditingController _heightInchesController = TextEditingController();
  final FocusNode _lengthFocusNode = FocusNode();
  final FocusNode _heightFocusNode = FocusNode();
  final TextEditingController _consultationNoteController =
      TextEditingController();
  static const List<String> _pillarOptions = [
    'Without MS Pillar',
    'With MS Pillar',
  ];
  String? _selectedPillarOption = 'Without MS Pillar';
  bool _automaticGate = false;
  late final TapGestureRecognizer _reachTeamRecognizer;
  bool _routePrefillApplied = false;
  bool _didRestoreDraft = false;

  String _lengthTextWithFtUnit(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '0ft';
    if (t.toLowerCase().endsWith(FeetTextInputFormatter.unit)) return t;
    return '${t}ft';
  }

  @override
  void initState() {
    super.initState();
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
    _lengthFeetController.dispose();
    _lengthInchesController.dispose();
    _heightFeetController.dispose();
    _heightInchesController.dispose();
    _consultationNoteController.dispose();
    _lengthFocusNode.dispose();
    _heightFocusNode.dispose();
    _reachTeamRecognizer.dispose();
    super.dispose();
  }

  void _syncSplitControllersFromMainValues() {
    final length = FeetInchesConverter.splitFromFeetText(
      _lengthController.text,
    );
    _lengthFeetController.text = length.feet == 0 ? '' : '${length.feet}';
    _lengthInchesController.text = length.inches == 0 ? '' : '${length.inches}';
    final height = FeetInchesConverter.splitFromFeetText(
      _heightController.text,
    );
    _heightFeetController.text = height.feet == 0 ? '' : '${height.feet}';
    _heightInchesController.text = height.inches == 0 ? '' : '${height.inches}';
  }

  void _updateMainDimensionFromSplit({required bool isLength}) {
    final next = FeetInchesConverter.formatFeetText(
      feetText: isLength
          ? _lengthFeetController.text
          : _heightFeetController.text,
      inchesText: isLength
          ? _lengthInchesController.text
          : _heightInchesController.text,
    );
    final controller = isLength ? _lengthController : _heightController;
    if (controller.text == next) return;
    controller.text = next;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = RouteArgs.fromContext(context);
    if (!_routePrefillApplied) {
      _routePrefillApplied = true;
      _applyRoutePrefill(args);
    }
    if (!_didRestoreDraft) {
      _didRestoreDraft = true;
      _restoreDraft(args);
    }
  }

  void _applyRoutePrefill(Map<String, dynamic> args) {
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
    final automaticGate = RouteArgs.boolValue(args, 'prefillAutomaticGate');
    if (automaticGate != null) {
      _automaticGate = automaticGate;
      didPrefill = true;
    }
    final iconArgs = <String, dynamic>{
      'prefillFolderIconId': RouteArgs.string(args, 'prefillFolderIconId'),
      'prefillFolderIconCodePoint': RouteArgs.intValue(
        args,
        'prefillFolderIconCodePoint',
      ),
    };
    final resolvedIcon = EstimateFolderIcons.resolvedIdFromArgumentsMap(
      iconArgs,
    );
    if (resolvedIcon != EstimateFolderIcons.defaultId ||
        RouteArgs.string(args, 'prefillFolderIconId') != null ||
        RouteArgs.intValue(args, 'prefillFolderIconCodePoint') != null) {
      _selectedFolderIconId = resolvedIcon;
      didPrefill = true;
    }
    if (didPrefill && mounted) {
      _syncSplitControllersFromMainValues();
      setState(() {});
    }
  }

  ResponsivePageData? _pageData;

  void _onDimensionsFormChanged() {
    if (mounted) setState(() {});
    _saveDraft();
  }

  String _draftFlowType(Map<String, dynamic> args) {
    final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
    return EstimateDraftFlowTypes.linear(flowKind);
  }

  Future<void> _restoreDraft(Map<String, dynamic> args) async {
    if (_isBoardEstimateRoute(args)) return;
    final hasExplicitPrefill =
        RouteArgs.string(args, 'prefillEstimateName')?.trim().isNotEmpty ==
            true ||
        RouteArgs.string(args, 'prefillLength')?.trim().isNotEmpty == true ||
        RouteArgs.string(args, 'prefillHeight')?.trim().isNotEmpty == true ||
        RouteArgs.string(args, 'prefillPillarOption')?.trim().isNotEmpty ==
            true ||
        RouteArgs.string(args, 'existingEstimateDesignId')?.trim().isNotEmpty ==
            true;
    if (hasExplicitPrefill) return;
    final draft = await loadCurrentScopeEstimateDraft(
      flowType: _draftFlowType(args),
    );
    if (!mounted || draft == null) return;
    final payload = draft.payload;
    setState(() {
      _estimateNameController.text = (payload['estimateName'] ?? '').toString();
      final length = (payload['length'] ?? '').toString().trim();
      if (length.isNotEmpty) {
        _lengthController.text = _lengthTextWithFtUnit(length);
      }
      final height = (payload['height'] ?? '').toString().trim();
      if (height.isNotEmpty) {
        _heightController.text = _lengthTextWithFtUnit(height);
      }
      final pillar = (payload['pillarOption'] ?? '').toString().trim();
      if (_pillarOptions.contains(pillar)) {
        _selectedPillarOption = pillar;
      }
      _automaticGate = payload['automaticGate'] == true;
      final folderIconId = (payload['folderIconId'] ?? '').toString().trim();
      if (folderIconId.isNotEmpty) {
        _selectedFolderIconId = folderIconId;
      }
    });
    _syncSplitControllersFromMainValues();
  }

  Future<void> _saveDraft() {
    final args = RouteArgs.fromContext(context);
    if (_isBoardEstimateRoute(args)) {
      return Future<void>.value();
    }
    return HomeownerEstimateFeatureAccess.saveDraft(
      draftId: _draftFlowType(args),
      flowType: _draftFlowType(args),
      draftKey: EstimateDraftKeys.latest,
      payload: <String, dynamic>{
        'estimateName': _estimateNameController.text.trim(),
        'length': _lengthController.text.trim(),
        'height': _heightController.text.trim(),
        if (_selectedPillarOption != null)
          'pillarOption': _selectedPillarOption,
        'automaticGate': _automaticGate,
        'folderIconId': _selectedFolderIconId,
      },
      linkedEstimateLocalId: RouteArgs.string(args, 'existingEstimateDesignId'),
    );
  }

  static double _parseFeetNumeric(String raw) {
    final normalized = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(normalized) ?? 0;
  }

  bool _isBoardEstimateRoute(Map<String, dynamic> args) {
    final boardEstimateId = RouteArgs.string(args, 'boardEstimateId');
    return RouteArgs.boolValue(args, 'boardEstimateMode') == true ||
        (boardEstimateId?.startsWith('board-estimate-') ?? false);
  }

  /// Width/length and height must be greater than 0; main gate needs pillar.
  bool _canProceedNext({required bool isMainGateFlow}) {
    if (_parseFeetNumeric(_lengthController.text) <= 0) return false;
    if (_parseFeetNumeric(_heightController.text) <= 0) return false;
    if (isMainGateFlow && _selectedPillarOption == null) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final args = RouteArgs.fromContext(context);
    final flowKind = RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
    final isMainGateFlow = flowKind == 'mainGate';
    final isCeilingsFlow = flowKind == 'ceilings';
    final displayLabel = _dimensionsFlowDisplayLabel(args);
    final dimensionsTitle = 'Enter $displayLabel Dimensions';

    return ResponsivePage(
      designWidth: HomeOwnerSafetyGrillsDimensionsPage._designWidth,
      designHeight: HomeOwnerSafetyGrillsDimensionsPage._designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackgroundOf(context),
      statusBarBackgroundColor: HomeOwnerMintSheetColors.mintBackgroundOf(
        context,
      ),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      // This route positions its floating wizard footer from viewInsets. Keeping
      // Scaffold resizing enabled would apply the keyboard height twice.
      resizeToAvoidBottomInset: false,
      builder: (context, data) {
        _pageData = data;
        final contentWidth = homeOwnerConstrainedContentWidth(
          data,
          tabletWidthFactor: 0.76,
          maxWidth: 820.0,
        );
        // Same [Stack] + full-bleed backdrop as [HomeOwnerMainShell] / other mint
        // flows so the strip under [HomeOwnerProgressChromeFooter] stays the app mint
        // (not the platform default grey).
        return HomeOwnerStackedRouteWithBottomChrome(
          data: data,
          backdrop: HomeOwnerMintSheetColors.mintBackgroundOf(context),
          main: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              homeOwnerTabletInset(data),
              data.sy(59),
              homeOwnerTabletInset(data),
              data.sy(24) +
                  HomeOwnerStackedNavLayout.scrollBottomOnly(
                    context,
                    data,
                  ).bottom,
            ),
            child: Center(
              child: SizedBox(
                width: contentWidth,
                child: Column(
                  children: [
                    _buildTopBar(data),
                    SizedBox(height: data.sy(37)),
                    Text(
                      displayLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark ? AppColors.darkText : Colors.black,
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
                        color: isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF646464),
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
                      isDark: isDark,
                      isMainGateFlow: isMainGateFlow,
                      isCeilingsFlow: isCeilingsFlow,
                    ),
                    SizedBox(height: data.sy(14)),
                    _buildEstimateNameSection(data),
                  ],
                ),
              ),
            ),
          ),
          bottom: _buildFooter(data, args, isMainGateFlow: isMainGateFlow),
        );
      },
    );
  }

  Widget _buildTopBar(ResponsivePageData data) {
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: '',
      onBack: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildDimensionsCard(
    ResponsivePageData data,
    String dimensionsTitle, {
    required bool isDark,
    required bool isMainGateFlow,
    required bool isCeilingsFlow,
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
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dimensionsTitle,
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
          SizedBox(height: data.sy(16)),
          Text(
            'Enter dimensions in feet and inches',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(12)),
          _buildLabeledField(
            data: data,
            label: isCeilingsFlow
                ? 'Length'
                : (isMainGateFlow ? 'Width' : 'Length'),
            controller: _lengthController,
            feetController: _lengthFeetController,
            inchesController: _lengthInchesController,
            useFeetInchesEntry: false,
            hintText: '0ft',
            onFeetInchesChanged: () =>
                _updateMainDimensionFromSplit(isLength: true),
          ),
          SizedBox(height: data.sy(12)),
          _buildLabeledField(
            data: data,
            label: isCeilingsFlow ? 'Width' : 'Height',
            controller: _heightController,
            feetController: _heightFeetController,
            inchesController: _heightInchesController,
            useFeetInchesEntry: false,
            hintText: '0ft',
            onFeetInchesChanged: () =>
                _updateMainDimensionFromSplit(isLength: false),
          ),
          if (isMainGateFlow) ...[
            SizedBox(height: data.sy(12)),
            _buildMainGateDropdownPlaceholder(data),
            SizedBox(height: data.sy(14)),
            _buildAutomaticGateToggle(data),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Matches `home_owner_aluminum_panels_details_page` underlined dropdown theme.
    final dropdownTheme = Theme.of(context).copyWith(
      canvasColor: isDark ? AppColors.darkSurface : Colors.white,
      highlightColor: isDark
          ? AppColors.darkSurfaceElevated
          : const Color(0xFFEFF4F1),
      splashColor: Colors.transparent,
      hoverColor: isDark
          ? AppColors.darkSurfaceElevated
          : const Color(0xFFF5F7F6),
      focusColor: isDark
          ? AppColors.darkSurfaceElevated
          : const Color(0xFFEFF4F1),
    );
    final fieldStyle = TextStyle(
      color: isDark ? AppColors.darkMutedText : const Color(0xFF646464),
      fontSize: data.sp(14).clamp(13.0, 14.0),
      fontWeight: FontWeight.w400,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pillar Option',
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF252B42),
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
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? AppColors.darkBorder
                      : const Color(0xFFD7D7D7),
                ),
              ),
            ),
            child: Theme(
              data: dropdownTheme,
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedPillarOption,
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF090909),
                    size: data.sr(18).clamp(16.0, 18.0),
                  ),
                  style: fieldStyle,
                  dropdownColor: isDark ? AppColors.darkSurface : Colors.white,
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
                    _saveDraft();
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAutomaticGateToggle(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: Text(
            'Automatic Gate',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF252B42),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Switch.adaptive(
          value: _automaticGate,
          activeThumbColor: AppColors.primaryGrStart,
          onChanged: (value) {
            setState(() => _automaticGate = value);
            _saveDraft();
          },
        ),
      ],
    );
  }

  Widget _buildEstimateNameSection(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Estimate Name',
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF1F1F39),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: data.sy(8)),
        Container(
          height: data.sy(49).clamp(46.0, 50.0),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
            ),
          ),
          child: Row(
            children: [
              SizedBox(width: data.sx(8)),
              _buildFolderIconPicker(data),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: TextField(
                  controller: _estimateNameController,
                  scrollPadding: _keyboardAwareFieldScrollPadding(data),
                  decoration: InputDecoration(
                    hintText: 'Enter name..',
                    hintStyle: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : Color(0xFF646464),
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF1F1F39),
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
    await showEstimateFolderIconAnchorMenu(
      context: context,
      data: data,
      anchorKey: _folderIconButtonKey,
      selectedId: _selectedFolderIconId,
      onSelected: (id) => setState(() => _selectedFolderIconId = id),
    );
    _saveDraft();
  }

  Widget _buildFolderIconPicker(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonSize = data.sr(32).clamp(30.0, 32.0);
    return InkWell(
      key: _folderIconButtonKey,
      borderRadius: BorderRadius.circular(data.sr(10)),
      onTap: () => _showFolderIconMenu(data),
      child: Container(
        width: buttonSize,
        height: buttonSize,
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurfaceElevated
              : const Color(0xFFF0F5F3),
          borderRadius: BorderRadius.circular(data.sr(10)),
        ),
        child: Center(
          child: EstimateFolderIcons.iconWidgetForId(
            _selectedFolderIconId,
            size: data.sr(20).clamp(18.0, 20.0),
            color: AppColors.primaryGrStart,
          ),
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
                                  scrollPadding: EdgeInsets.only(
                                    bottom:
                                        MediaQuery.viewInsetsOf(
                                          context,
                                        ).bottom +
                                        data.sy(24),
                                  ),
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
    required TextEditingController feetController,
    required TextEditingController inchesController,
    required bool useFeetInchesEntry,
    required String hintText,
    required VoidCallback onFeetInchesChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
            color: isDark ? AppColors.darkText : const Color(0xFF1F1F39),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        SizedBox(height: data.sy(8)),
        if (!useFeetInchesEntry)
          SizedBox(
            height: data.sy(49).clamp(46.0, 50.0),
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              scrollPadding: _keyboardAwareFieldScrollPadding(data),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: const <TextInputFormatter>[
                FeetTextInputFormatter(),
              ],
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF646464),
                  fontSize: data.sp(16).clamp(14.0, 16.0),
                  fontWeight: FontWeight.w400,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: data.sx(23)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(data.sr(14)),
                  borderSide: BorderSide(
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFD7D7D7),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(data.sr(14)),
                  borderSide: BorderSide(
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFD7D7D7),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(data.sr(14)),
                  borderSide: const BorderSide(color: Color(0xFF4C8F70)),
                ),
              ),
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF646464),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w400,
                height: 1.7,
              ),
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: data.sy(49).clamp(46.0, 50.0),
                  child: TextField(
                    controller: feetController,
                    scrollPadding: _keyboardAwareFieldScrollPadding(data),
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: (_) => onFeetInchesChanged(),
                    decoration: InputDecoration(
                      hintText: 'Feet',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: data.sx(16),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(data.sr(14)),
                        borderSide: BorderSide(
                          color: isDark
                              ? AppColors.darkBorder
                              : const Color(0xFFD7D7D7),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(data.sr(14)),
                        borderSide: const BorderSide(color: Color(0xFF4C8F70)),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: SizedBox(
                  height: data.sy(49).clamp(46.0, 50.0),
                  child: TextField(
                    controller: inchesController,
                    scrollPadding: _keyboardAwareFieldScrollPadding(data),
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: (value) {
                      final parsed = int.tryParse(value) ?? 0;
                      if (parsed > 11) {
                        inchesController.text = '11';
                        inchesController.selection =
                            const TextSelection.collapsed(offset: 2);
                      }
                      onFeetInchesChanged();
                    },
                    decoration: InputDecoration(
                      hintText: 'Inches',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: data.sx(16),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(data.sr(14)),
                        borderSide: BorderSide(
                          color: isDark
                              ? AppColors.darkBorder
                              : const Color(0xFFD7D7D7),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(data.sr(14)),
                        borderSide: const BorderSide(color: Color(0xFF4C8F70)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  EdgeInsets _keyboardAwareFieldScrollPadding(ResponsivePageData data) {
    return EdgeInsets.only(
      bottom:
          data.keyboardBottomInset +
          data.homeOwnerShellNavOverlayHeight(context) +
          data.sy(24),
    );
  }

  Widget _buildFooter(
    ResponsivePageData data,
    Map<String, dynamic> args, {
    required bool isMainGateFlow,
  }) {
    final canProceed = _canProceedNext(isMainGateFlow: isMainGateFlow);
    return HomeOwnerProgressChromeFooter(
      data: data,
      child: Row(
        children: [
          HomeOwnerWizardProgressStepper(data: data, currentStep: 2),
          const Spacer(),
          HomeOwnerWizardNextButton(
            data: data,
            enabled: canProceed,
            onPressed: () {
              final flowKind =
                  RouteArgs.string(args, 'flowKind') ?? 'safetyGrills';
              final isMainGate = flowKind == 'mainGate';
              final isCeilings = flowKind == 'ceilings';
              final isDoorFlow =
                  flowKind == 'entranceDoor' || flowKind == 'roomDoor';
              final productId = RouteArgs.string(args, 'productId');
              final existingDesignId = RouteArgs.string(
                args,
                'existingEstimateDesignId',
              )?.trim();
              final nextArgs = <String, dynamic>{
                'estimateName': _estimateNameController.text.trim(),
                'length': _lengthController.text.trim(),
                'height': _heightController.text.trim(),
                if (RouteArgs.string(args, 'description')?.trim().isNotEmpty ==
                    true)
                  'productDescription': RouteArgs.string(
                    args,
                    'description',
                  )!.trim(),
                if (RouteArgs.string(args, 'designId')?.trim().isNotEmpty ==
                    true)
                  'inspirationDesignId': RouteArgs.string(
                    args,
                    'designId',
                  )!.trim(),
                if (_selectedPillarOption != null)
                  'pillarOption': _selectedPillarOption,
                'previewImageAsset': RouteArgs.string(
                  args,
                  'previewImageAsset',
                ),
                if (RouteArgs.stringList(args, 'previewImageAssets') != null)
                  'previewImageAssets': RouteArgs.stringList(
                    args,
                    'previewImageAssets',
                  )!,
                'flowLabel': _dimensionsFlowDisplayLabel(args),
                if (RouteArgs.string(args, 'railingsGrillsLine') != null &&
                    RouteArgs.string(
                      args,
                      'railingsGrillsLine',
                    )!.trim().isNotEmpty)
                  'railingsGrillsLine': RouteArgs.string(
                    args,
                    'railingsGrillsLine',
                  )!.trim(),
                if (RouteArgs.string(args, 'ceilingRoomId') != null &&
                    RouteArgs.string(args, 'ceilingRoomId')!.trim().isNotEmpty)
                  'ceilingRoomId': RouteArgs.string(
                    args,
                    'ceilingRoomId',
                  )!.trim(),
                if (isDoorFlow) 'flowKind': flowKind,
                if (_isBoardEstimateRoute(args)) 'boardEstimateMode': true,
                if (RouteArgs.string(args, 'boardEstimateId') != null)
                  'boardEstimateId': RouteArgs.string(args, 'boardEstimateId'),
                'folderIconId': _selectedFolderIconId,
                if (isMainGate) 'automaticGate': _automaticGate,
                if (productId != null && productId.isNotEmpty)
                  'productId': productId,
                if (!(isMainGate &&
                        productId != null &&
                        productId.isNotEmpty) &&
                    args['materialPricePerSqft'] != null)
                  'materialPricePerSqft': args['materialPricePerSqft'],
              };
              final boardEstimateId = RouteArgs.string(args, 'boardEstimateId');
              if (boardEstimateId != null && boardEstimateId.isNotEmpty) {
                nextArgs['estimateDesignId'] = boardEstimateId;
              } else if (existingDesignId != null &&
                  existingDesignId.isNotEmpty) {
                nextArgs['estimateDesignId'] = existingDesignId;
              } else {
                nextArgs['estimateSessionId'] =
                    DateTime.now().millisecondsSinceEpoch;
              }
              AppRouter.push(
                context,
                isMainGate
                    ? AppRouter.homeOwnerMainGateEstimate
                    : isCeilings
                    ? AppRouter.homeOwnerCeilingsEstimate
                    : AppRouter.homeOwnerSafetyGrillsEstimate,
                arguments: nextArgs,
              );
            },
          ),
        ],
      ),
    );
  }
}

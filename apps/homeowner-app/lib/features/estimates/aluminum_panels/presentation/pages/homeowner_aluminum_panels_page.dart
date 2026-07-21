import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/estimates/shared/presentation/support/estimate_draft_support.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/presentation/widgets/estimate_folder_icon_anchor_menu.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_progress_chrome_footer.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_next_button.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_progress_stepper.dart';
import 'package:app/shared/presentation/feet_inches_converter.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/presentation/feet_text_input_formatter.dart';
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
  final TextEditingController _lengthFeetController = TextEditingController();
  final TextEditingController _lengthInchesController = TextEditingController();
  final TextEditingController _heightFeetController = TextEditingController();
  final TextEditingController _heightInchesController = TextEditingController();
  final TextEditingController _estimateNameController = TextEditingController();
  final FocusNode _lengthFocusNode = FocusNode();
  final FocusNode _heightFocusNode = FocusNode();

  int _panelCount = 1;
  String _selectedFolderIconId = EstimateFolderIcons.defaultId;
  final GlobalKey _folderIconButtonKey = GlobalKey();
  bool _didRestoreDraft = false;
  List<Map<String, dynamic>> _restoredPanelDrafts = const [];
  bool _galleryFirstToSummary = false;
  String _designId = 'aluminum-panel-design';
  String? _productId;
  String _selectedTitle = 'Wardrobe Panel Design';
  String? _previewImageAsset;
  String? _previewImageUrl;
  List<String>? _previewImageAssets;
  String _flowLabel = 'Wardrobe Panels';
  double? _materialPricePerSqft;
  bool _boardEstimateMode = false;
  String? _boardEstimateId;

  void _increasePanelCount() {
    setState(() {
      _panelCount += 1;
    });
    _saveDraft();
  }

  void _decreasePanelCount() {
    if (_panelCount <= 1) return;
    setState(() {
      _panelCount -= 1;
    });
    _saveDraft();
  }

  void _onDimensionOrNameChanged() {
    if (mounted) setState(() {});
    _saveDraft();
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
    _lengthFeetController.dispose();
    _lengthInchesController.dispose();
    _heightFeetController.dispose();
    _heightInchesController.dispose();
    _estimateNameController.dispose();
    _lengthFocusNode.dispose();
    _heightFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didRestoreDraft) return;
    _didRestoreDraft = true;
    final args = RouteArgs.fromContext(context);
    _galleryFirstToSummary =
        RouteArgs.boolValue(args, 'galleryFirstToSummary') ?? false;
    _designId = RouteArgs.string(args, 'designId') ?? _designId;
    _productId = RouteArgs.string(args, 'productId');
    _selectedTitle = RouteArgs.string(args, 'title') ?? _selectedTitle;
    _previewImageAsset = RouteArgs.string(args, 'previewImageAsset');
    _previewImageUrl = RouteArgs.string(args, 'previewImageUrl');
    _previewImageAssets = RouteArgs.stringList(args, 'previewImageAssets');
    _flowLabel = RouteArgs.string(args, 'flowLabel') ?? _flowLabel;
    _materialPricePerSqft = RouteArgs.doubleValue(args, 'materialPricePerSqft');
    _boardEstimateMode =
        RouteArgs.boolValue(args, 'boardEstimateMode') ?? false;
    _boardEstimateId = RouteArgs.string(args, 'boardEstimateId');
    _restoreDraft();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: HomeOwnerAluminumPanelsPage._designWidth,
      designHeight: HomeOwnerAluminumPanelsPage._designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackgroundOf(context),
      statusBarBackgroundColor: HomeOwnerMintSheetColors.mintBackgroundOf(
        context,
      ),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      resizeToAvoidBottomInset: true,
      builder: (context, data) {
        final totalFooterHeight = data.homeOwnerBottomNavOuterHeight;
        final heroHeight = data.sy(308).clamp(280.0, 320.0);
        final contentStartAtOverlay = heroHeight * 0.62;
        final topBarTop = data.sy(59);
        final topBarH = data.sy(32).clamp(30.0, 36.0);
        final dimensionsTopSpacer =
            (contentStartAtOverlay - topBarTop - topBarH).clamp(0.0, 9999.0);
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
                      homeOwnerTabletInset(data),
                      topBarTop,
                      homeOwnerTabletInset(data),
                      0,
                    ),
                    child: _buildTopBar(data),
                  ),
                  SizedBox(height: dimensionsTopSpacer),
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
                          offset: Offset(0, -data.sy(10)),
                          child: _buildDimensionsCard(data),
                        ),
                        SizedBox(height: data.sy(8)),
                        _buildEstimateNameSection(data),
                      ],
                    ),
                  ),
                  SizedBox(height: responsiveNavSpacer),
                ],
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: _buildFooter(data)),
          ],
        );
      },
    );
  }

  Widget _buildHero(ResponsivePageData data) {
    final bgColor = HomeOwnerMintSheetColors.mintBackgroundOf(context);
    final heroHeight = data.sy(308).clamp(280.0, 320.0);
    return SizedBox(
      height: heroHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: ColoredBox(color: bgColor)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: heroHeight * 0.38,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [bgColor.withValues(alpha: 0.0), bgColor],
                  stops: const [0.0, 1.0],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'Wardrobe Panels',
      foregroundColor: isDark ? AppColors.darkText : const Color(0xFF090909),
      onBack: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildDimensionsCard(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
            'Number of Opening Panels',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(16)),
          Text(
            'Number of Opening Panels',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF1F1F39),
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
                  color: isDark ? AppColors.darkText : const Color(0xFF0A0A0A),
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
            'Wardrobe Dimensions',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(12)),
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
            label: 'Width',
            controller: _lengthController,
            hintText: '0ft',
            feetController: _lengthFeetController,
            inchesController: _lengthInchesController,
            useFeetInchesEntry: false,
            onFeetInchesChanged: () =>
                _updateMainDimensionFromSplit(isLength: true),
          ),
          SizedBox(height: data.sy(12)),
          _buildLabeledField(
            data: data,
            label: 'Height',
            controller: _heightController,
            hintText: '0ft',
            feetController: _heightFeetController,
            inchesController: _heightInchesController,
            useFeetInchesEntry: false,
            onFeetInchesChanged: () =>
                _updateMainDimensionFromSplit(isLength: false),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        width: data.sr(36).clamp(34.0, 36.0),
        height: data.sr(36).clamp(34.0, 36.0),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
          borderRadius: BorderRadius.circular(data.sr(8)),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
          ),
        ),
        child: Icon(
          icon,
          color: isDark ? AppColors.darkText : const Color(0xFF0A0A0A),
          size: data.sr(16).clamp(14.0, 16.0),
        ),
      ),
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
            height: 1.4,
          ),
        ),
        SizedBox(height: data.sy(8)),
        Container(
          height: data.sy(49).clamp(46.0, 50.0),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
            ),
          ),
          child: Row(
            children: [
              SizedBox(width: data.sx(5)),
              _buildFolderIconPicker(data),
              SizedBox(width: data.sx(8)),
              Expanded(
                child: TextField(
                  controller: _estimateNameController,
                  scrollPadding: EdgeInsets.only(
                    bottom:
                        MediaQuery.viewInsetsOf(context).bottom + data.sy(24),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter name..',
                    hintStyle: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF646464),
                      fontSize: data.sp(14).clamp(13.0, 14.0),
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF646464),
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
    await showEstimateFolderIconAnchorMenu(
      context: context,
      data: data,
      anchorKey: _folderIconButtonKey,
      selectedId: _selectedFolderIconId,
      onSelected: (id) => setState(() => _selectedFolderIconId = id),
    );
  }

  Widget _buildFolderIconPicker(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonSize = data.sr(40).clamp(36.0, 40.0);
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
            size: data.sr(24),
            color: AppColors.primaryGrStart,
          ),
        ),
      ),
    );
  }

  Widget _buildLabeledField({
    required ResponsivePageData data,
    required String label,
    required TextEditingController controller,
    required TextEditingController feetController,
    required TextEditingController inchesController,
    required bool useFeetInchesEntry,
    required VoidCallback onFeetInchesChanged,
    String? hintText,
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
              scrollPadding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom + data.sy(24),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: <TextInputFormatter>[
                FeetTextInputFormatter(allowEmpty: true),
              ],
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF9CA3AF),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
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

  Widget _buildFooter(ResponsivePageData data) {
    final canProceed = _canProceedToDetails;
    return HomeOwnerProgressChromeFooter(
      data: data,
      child: Row(
        children: [
          HomeOwnerWizardProgressStepper(data: data, currentStep: 0),
          const Spacer(),
          HomeOwnerWizardNextButton(
            data: data,
            enabled: canProceed,
            onPressed: () {
              final sharedArgs = <String, dynamic>{
                'panelCount': _panelCount,
                'selectedPanelIndex': 0,
                if (_restoredPanelDrafts.isNotEmpty)
                  'panelDrafts': _restoredPanelDrafts,
                'length': _lengthController.text.trim(),
                'height': _heightController.text.trim(),
                'estimateName': _estimateNameController.text.trim(),
                'folderIconId': _selectedFolderIconId,
              };
              if (_galleryFirstToSummary) {
                AppRouter.push(
                  context,
                  AppRouter.homeOwnerAluminumPanelsSummary,
                  arguments: <String, dynamic>{
                    ...sharedArgs,
                    'designId': _designId,
                    if (_productId?.trim().isNotEmpty == true)
                      'productId': _productId!.trim(),
                    'title': _selectedTitle,
                    'previewImageAsset': _previewImageAsset,
                    'previewImageUrl': _previewImageUrl,
                    if (_previewImageAssets != null)
                      'previewImageAssets': _previewImageAssets,
                    'flowLabel': _flowLabel,
                    if (_materialPricePerSqft != null)
                      'materialPricePerSqft': _materialPricePerSqft,
                    if (_boardEstimateMode) 'boardEstimateMode': true,
                    if (_boardEstimateId != null)
                      'boardEstimateId': _boardEstimateId,
                  },
                );
                return;
              }
              AppRouter.push(
                context,
                AppRouter.homeOwnerAluminumPanelsDetails,
                arguments: sharedArgs,
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _restoreDraft() async {
    final args = RouteArgs.fromContext(context);
    final existingEstimateDesignId = RouteArgs.string(
      args,
      'existingEstimateDesignId',
    );
    if (existingEstimateDesignId?.trim().isNotEmpty == true) {
      final restoredDrafts = <Map<String, dynamic>>[];
      final rawDrafts = args['panelDrafts'];
      if (rawDrafts is List) {
        for (final row in rawDrafts) {
          if (row is Map) {
            restoredDrafts.add(Map<String, dynamic>.from(row));
          }
        }
      }
      setState(() {
        final panelCount = RouteArgs.intValue(args, 'panelCount');
        if (panelCount != null && panelCount > 0) {
          _panelCount = panelCount;
        }
        _lengthController.text = RouteArgs.string(args, 'length') ?? '';
        _heightController.text = RouteArgs.string(args, 'height') ?? '';
        _estimateNameController.text =
            RouteArgs.string(args, 'estimateName') ?? _selectedTitle;
        _selectedFolderIconId =
            RouteArgs.string(args, 'prefillFolderIconId') ??
            _selectedFolderIconId;
        _restoredPanelDrafts = restoredDrafts;
      });
      _syncSplitControllersFromMainValues();
      return;
    }
    final draft = await loadCurrentScopeEstimateDraft(
      flowType: EstimateDraftFlowTypes.aluminumPanels,
    );
    if (!mounted || draft == null) return;
    final payload = draft.payload;
    final restoredDrafts = <Map<String, dynamic>>[];
    final rawDrafts = payload['panelDrafts'];
    if (rawDrafts is List) {
      for (final row in rawDrafts) {
        if (row is Map) {
          restoredDrafts.add(Map<String, dynamic>.from(row));
        }
      }
    }
    setState(() {
      final panelCount = int.tryParse('${payload['panelCount'] ?? ''}');
      if (panelCount != null && panelCount > 0) {
        _panelCount = panelCount;
      }
      _lengthController.text = (payload['length'] ?? '').toString();
      _heightController.text = (payload['height'] ?? '').toString();
      _estimateNameController.text = (payload['estimateName'] ?? '').toString();
      final folderIconId = (payload['folderIconId'] ?? '').toString().trim();
      if (folderIconId.isNotEmpty) {
        _selectedFolderIconId = folderIconId;
      }
      _restoredPanelDrafts = restoredDrafts;
    });
    _syncSplitControllersFromMainValues();
  }

  Future<void> _saveDraft() {
    return HomeownerEstimateFeatureAccess.saveDraft(
      draftId: EstimateDraftFlowTypes.aluminumPanels,
      flowType: EstimateDraftFlowTypes.aluminumPanels,
      draftKey: EstimateDraftKeys.latest,
      payload: <String, dynamic>{
        'panelCount': _panelCount,
        'length': _lengthController.text.trim(),
        'height': _heightController.text.trim(),
        'estimateName': _estimateNameController.text.trim(),
        'folderIconId': _selectedFolderIconId,
        if (_restoredPanelDrafts.isNotEmpty)
          'panelDrafts': _restoredPanelDrafts,
      },
    );
  }
}

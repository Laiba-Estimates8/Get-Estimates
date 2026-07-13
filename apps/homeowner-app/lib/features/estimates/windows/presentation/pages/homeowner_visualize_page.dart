import 'package:app/app/router/app_router.dart';
import 'package:app/features/estimates/shared/domain/support/aluminum_company_options.dart';
import 'package:app/features/estimates/shared/presentation/support/estimate_draft_support.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/features/estimates/shared/domain/support/upvc_material_origin_options.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/presentation/widgets/estimate_folder_icon_anchor_menu.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_progress_chrome_footer.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_next_button.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_progress_stepper.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

/// Homeowner **Window estimate** entry: material (+ optional estimate name), then **Next** starts
/// the per-window flow **Dims → Window style → Inspiration gallery → Summary** (each tab
/// repeats that sequence when added).
class HomeOwnerWindowEstimatePage extends StatefulWidget {
  const HomeOwnerWindowEstimatePage({super.key});

  @override
  State<HomeOwnerWindowEstimatePage> createState() =>
      _HomeOwnerWindowEstimatePageState();
}

class _HomeOwnerWindowEstimatePageState
    extends State<HomeOwnerWindowEstimatePage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _previewImageAsset = 'assets/images/window_estimate_preview.png';
  static const _aluminumPreviewImageAsset =
      'assets/images/frame_12_aluminum_preview.png';
  static const _upvcPreviewImageAsset = 'assets/images/frame_upvc_preview.png';
  static const _aluminumImageAsset =
      'assets/images/window_estimate_aluminum.png';
  static const _upvcImageAsset = 'assets/images/window_estimate_upvc.png';

  String? _selectedMaterial = 'Aluminum';
  int _windowCount = 1;
  String? _selectedOrigin;
  String? _selectedCompany;
  String _selectedFolderIconId = EstimateFolderIcons.defaultId;
  final GlobalKey _folderIconButtonKey = GlobalKey();
  final TextEditingController _estimateNameController = TextEditingController();
  bool _didPrecacheImages = false;
  bool _didRestoreDraft = false;
  List<Map<String, dynamic>> _restoredWindowEstimates = const [];

  @override
  void initState() {
    super.initState();
    _estimateNameController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void reassemble() {
    super.reassemble();
    if (_selectedMaterial == 'UPVC' &&
        _selectedOrigin != null &&
        _selectedOrigin!.isNotEmpty) {
      _selectedOrigin = normalizeUpvcMaterialOrigin(_selectedOrigin!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didRestoreDraft) {
      _didRestoreDraft = true;
      _restoreDraft();
    }
    if (_didPrecacheImages) return;
    _didPrecacheImages = true;
    // Preload local image assets used in this screen.
    precacheImage(const AssetImage(_previewImageAsset), context);
    precacheImage(const AssetImage(_aluminumPreviewImageAsset), context);
    precacheImage(const AssetImage(_upvcPreviewImageAsset), context);
    precacheImage(const AssetImage(_aluminumImageAsset), context);
    precacheImage(const AssetImage(_upvcImageAsset), context);
  }

  @override
  void dispose() {
    _estimateNameController.removeListener(_onFormChanged);
    _estimateNameController.dispose();
    super.dispose();
  }

  Future<void> _restoreDraft() async {
    final draft = await loadCurrentScopeEstimateDraft(
      flowType: EstimateDraftFlowTypes.windows,
    );
    if (!mounted || draft == null) return;
    final payload = draft.payload;
    final restoredRows = <Map<String, dynamic>>[];
    final rawRows = payload['windowEstimates'];
    if (rawRows is List) {
      for (final row in rawRows) {
        if (row is Map) {
          restoredRows.add(Map<String, dynamic>.from(row));
        }
      }
    }
    setState(() {
      final material = (payload['materialType'] ?? '').toString().trim();
      if (material == 'Aluminum' || material == 'UPVC') {
        _selectedMaterial = material;
      }
      final windowCount = int.tryParse('${payload['windowCount'] ?? ''}');
      if (windowCount != null && windowCount > 0) {
        _windowCount = windowCount;
      }
      final estimateName = (payload['estimateName'] ?? '').toString().trim();
      if (estimateName.isNotEmpty) {
        _estimateNameController.text = estimateName;
      }
      final folderIconId = (payload['folderIconId'] ?? '').toString().trim();
      if (folderIconId.isNotEmpty) {
        _selectedFolderIconId = folderIconId;
      }
      final company = (payload['company'] ?? '').toString().trim();
      if (company.isNotEmpty) {
        _selectedCompany = company;
      }
      final origin = (payload['materialOrigin'] ?? '').toString().trim();
      if (origin.isNotEmpty) {
        _selectedOrigin = normalizeUpvcMaterialOrigin(origin);
      }
      _restoredWindowEstimates = restoredRows;
    });
  }

  bool _canProceedToDetails() {
    if (_selectedMaterial == null) return false;
    if (_selectedMaterial == 'Aluminum' &&
        (_selectedCompany == null || _selectedCompany!.trim().isEmpty)) {
      return false;
    }
    if (_selectedMaterial == 'UPVC' &&
        (_selectedOrigin == null || _selectedOrigin!.trim().isEmpty)) {
      return false;
    }
    if (_windowCount < 1) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      resizeToAvoidBottomInset: true,
      builder: (context, data) {
        return Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  homeOwnerTabletInset(data),
                  data.sy(59),
                  homeOwnerTabletInset(data),
                  data.stackedProgressChromeContentBottomPad(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTopBar(context, data),
                    SizedBox(height: data.sy(24)),
                    _buildMainCard(data),
                    SizedBox(height: data.sy(16)),
                    _buildEstimateNameSection(data),
                  ],
                ),
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: _buildFooter(data)),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'Window Estimate',
      foregroundColor: isDark ? Colors.white : const Color(0xFF090909),
      onBack: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }
        AppRouter.go(context, AppRouter.homeOwnerInterface);
      },
    );
  }

  Widget _buildMainCard(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasMaterial = _selectedMaterial != null;
    final isAluminumSelected = _selectedMaterial == 'Aluminum';
    final previewAsset = !hasMaterial
        ? _previewImageAsset
        : isAluminumSelected
        ? _aluminumPreviewImageAsset
        : _upvcPreviewImageAsset;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(data.sr(25)),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        data.sx(21),
        data.sy(28),
        data.sx(21),
        data.sy(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose Material Type',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(16)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(10)),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFF0F5F3),
              borderRadius: BorderRadius.circular(data.sr(25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info,
                      size: data.sr(16),
                      color: const Color(0xFF4C8F70),
                    ),
                    SizedBox(width: data.sx(10)),
                    Expanded(
                      child: Text(
                        hasMaterial ? _selectedMaterial! : 'Material type',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkText
                              : const Color(0xFF4A5565),
                          fontSize: data.sp(16).clamp(14.0, 16.0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: data.sy(6)),
                Text(
                  hasMaterial
                      ? 'You Choose $_selectedMaterial Type'
                      : 'Select Aluminum or UPVC below',
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF4A5565),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  !hasMaterial
                      ? 'Choose a material to see benefits and a sample preview.'
                      : isAluminumSelected
                      ? 'Aluminum window frames offer exceptional durability, slim modern aesthetics, and cost-effective performance for any home.'
                      : 'uPVC window frames provide superior thermal insulation, excellent soundproofing, and zero maintenance for any home.',
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF646464),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: data.sy(12)),
                ClipRRect(
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  child: SizedBox(
                    height: data.sy(105).clamp(92.0, 112.0),
                    width: double.infinity,
                    child: Image.asset(
                      previewAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          Container(color: const Color(0xFFC8D0CB)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: data.sy(16)),
          Row(
            children: [
              Expanded(
                child: _MaterialCard(
                  data: data,
                  title: 'Aluminum',
                  imageAsset: _aluminumImageAsset,
                  selected: _selectedMaterial == 'Aluminum',
                  onTap: () => setState(() {
                    _selectedMaterial = 'Aluminum';
                    _selectedCompany = null;
                  }),
                ),
              ),
              SizedBox(width: data.sx(16)),
              Expanded(
                child: _MaterialCard(
                  data: data,
                  title: 'UPVC',
                  imageAsset: _upvcImageAsset,
                  selected: _selectedMaterial == 'UPVC',
                  onTap: () => setState(() {
                    _selectedMaterial = 'UPVC';
                    _selectedOrigin = null;
                  }),
                ),
              ),
            ],
          ),
          if (hasMaterial) ...[
            SizedBox(height: data.sy(16)),
            Text(
              isAluminumSelected ? 'Company' : 'Select Material Origin',
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF1F1F39),
                fontSize: data.sp(12).clamp(11.0, 12.0),
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: data.sy(4)),
            DropdownButtonFormField<String>(
              key: ValueKey<String>(
                '${isAluminumSelected}_${isAluminumSelected ? _selectedCompany : _selectedOrigin}',
              ),
              initialValue: isAluminumSelected
                  ? _selectedCompany
                  : _selectedOrigin,
              isDense: true,
              menuMaxHeight: data.sy(240).clamp(180.0, 260.0),
              borderRadius: BorderRadius.circular(data.sr(12)),
              dropdownColor: isDark ? AppColors.darkSurface : Colors.white,
              hint: Text(
                isAluminumSelected
                    ? 'Select company'
                    : 'Select material origin',
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF9CA3AF),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                ),
              ),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: isDark ? Colors.white : const Color(0xFF0A0A0A),
                size: data.sr(18),
              ),
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF646464),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.only(
                  top: data.sy(10),
                  bottom: data.sy(8),
                ),
                border: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFD7D7D7),
                  ),
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFD7D7D7),
                  ),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFD7D7D7),
                  ),
                ),
              ),
              items:
                  (isAluminumSelected
                          ? kAluminumCompanyOptions
                          : kUpvcMaterialOriginOptions)
                      .map(
                        (entry) => DropdownMenuItem<String>(
                          value: entry,
                          child: Text(entry),
                        ),
                      )
                      .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  if (isAluminumSelected) {
                    _selectedCompany = value;
                  } else {
                    _selectedOrigin = normalizeUpvcMaterialOrigin(value);
                  }
                });
              },
            ),
          ],
          SizedBox(height: data.sy(16)),
          Text(
            'Number of windows',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Text(
            'Use + and − to set how many windows to include in this estimate.',
            style: TextStyle(
              color: isDark ? Colors.white : const Color(0xFF4C8F70),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(12)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StepButton(
                data: data,
                label: '-',
                onTap: _windowCount > 1
                    ? () => setState(
                        () => _windowCount = (_windowCount - 1).clamp(1, 99),
                      )
                    : null,
              ),
              SizedBox(width: data.sx(16)),
              SizedBox(
                width: data.sx(64).clamp(56.0, 64.0),
                child: Text(
                  '$_windowCount',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0A0A0A),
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
                  () => _windowCount = (_windowCount + 1).clamp(1, 99),
                ),
              ),
            ],
          ),
        ],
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
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(ResponsivePageData data) {
    final canProceed = _canProceedToDetails();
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
              final mat = _selectedMaterial!;
              AppRouter.push(
                context,
                AppRouter.homeOwnerWindowEstimateDetails,
                arguments: {
                  'windowCount': _windowCount,
                  'materialType': mat,
                  if (_restoredWindowEstimates.isNotEmpty)
                    'windowEstimates': _restoredWindowEstimates,
                  if (mat == 'Aluminum') 'company': _selectedCompany!,
                  if (mat == 'UPVC') 'materialOrigin': _selectedOrigin!,
                  'estimateName': _estimateNameController.text.trim(),
                  'folderIconId': _selectedFolderIconId,
                },
              );
            },
          ),
        ],
      ),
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
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({
    required this.data,
    required this.title,
    required this.imageAsset,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final String title;
  final String imageAsset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(14)),
      child: Container(
        height: data.sy(88).clamp(82.0, 90.0),
        padding: EdgeInsets.symmetric(vertical: data.sy(8)),
        decoration: BoxDecoration(
          color: selected
              ? (isDark
                    ? AppColors.darkSurfaceElevated
                    : const Color(0xFFF0F5F3))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(data.sr(14)),
          border: Border.all(
            color: selected
                ? const Color(0xFF4C8F70)
                : (isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7)),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF646464),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.window_outlined, size: 34),
                ),
              ),
            ),
          ],
        ),
      ),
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
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        width: data.sr(36).clamp(34.0, 36.0),
        height: data.sr(36).clamp(34.0, 36.0),
        decoration: BoxDecoration(
          color: enabled
              ? (isDark ? AppColors.darkSurfaceElevated : Colors.white)
              : (isDark ? AppColors.darkSurface : const Color(0xFFF3F4F6)),
          borderRadius: BorderRadius.circular(data.sr(8)),
          border: Border.all(
            color: isDark
                ? AppColors.darkBorder
                : (enabled ? const Color(0x1A000000) : const Color(0x0D000000)),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: enabled
                  ? (isDark ? Colors.white : const Color(0xFF0A0A0A))
                  : (isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF9CA3AF)),
              fontSize: data.sp(18).clamp(16.0, 18.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/aluminum_company_options.dart';
import 'package:app/core/home_owner/upvc_material_origin_options.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Homeowner **Window estimate** entry: material + estimate name, then **Next** starts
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
  IconData _selectedFolderIcon = Icons.folder_rounded;
  final GlobalKey _folderIconButtonKey = GlobalKey();
  static const List<IconData> _folderIconOptions = [
    Icons.folder_rounded,
    Icons.folder_open_rounded,
    Icons.delete_rounded,
    Icons.apps_rounded,
  ];
  final TextEditingController _estimateNameController = TextEditingController();
  bool _didPrecacheImages = false;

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
    if (_estimateNameController.text.trim().isEmpty) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final footerHeight = data.sy(64).clamp(58.0, 68.0);
        return Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  data.sx(16),
                  data.sy(59),
                  data.sx(16),
                  footerHeight + data.sy(24),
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
    return SizedBox(
      height: data.sy(32).clamp(30.0, 36.0),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
                return;
              }
              Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.homeOwnerInterface);
            },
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
                'Window Estimate',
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

  Widget _buildMainCard(ResponsivePageData data) {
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
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(data.sr(25)),
        border: Border.all(color: const Color(0xFFD7D7D7)),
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
              color: const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(16)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(10)),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F5F3),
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
                          color: const Color(0xFF4A5565),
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
                    color: const Color(0xFF4A5565),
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
                    color: const Color(0xFF646464),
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
                color: const Color(0xFF1F1F39),
                fontSize: data.sp(12).clamp(11.0, 12.0),
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: data.sy(4)),
            DropdownButtonFormField<String>(
              value: isAluminumSelected ? _selectedCompany : _selectedOrigin,
              isDense: true,
              menuMaxHeight: data.sy(240).clamp(180.0, 260.0),
              borderRadius: BorderRadius.circular(data.sr(12)),
              dropdownColor: Colors.white,
              hint: Text(
                isAluminumSelected
                    ? 'Select company'
                    : 'Select material origin',
                style: TextStyle(
                  color: const Color(0xFF9CA3AF),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                ),
              ),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: const Color(0xFF0A0A0A),
                size: data.sr(18),
              ),
              style: TextStyle(
                color: const Color(0xFF646464),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.only(
                  top: data.sy(10),
                  bottom: data.sy(8),
                ),
                border: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFD7D7D7)),
                ),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFD7D7D7)),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFD7D7D7)),
                ),
              ),
              items: (isAluminumSelected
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
              color: const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(12)),
          Text(
            'Number of windows',
            style: TextStyle(
              color: const Color(0xFF4C8F70),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w600,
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
                          () => _windowCount =
                              (_windowCount - 1).clamp(1, 99),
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
              SizedBox(width: data.sx(5)),
              _buildFolderIconPicker(data),
              SizedBox(width: data.sx(8)),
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
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(ResponsivePageData data) {
    final navHeight = data.sy(64).clamp(58.0, 68.0);
    final buttonWidth = data.sx(155).clamp(140.0, 155.0);
    final buttonHeight = data.sy(46).clamp(42.0, 46.0);
    final canProceed = _canProceedToDetails();
    return Container(
      height: navHeight,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
        boxShadow: [BoxShadow(color: Color(0x266E6BE8), blurRadius: 15)],
      ),
      padding: EdgeInsets.only(left: data.sx(25), right: data.sx(12)),
      child: Row(
        children: [
          _ProgressStepper(data: data, activeStep: 0),
          const Spacer(),
          SizedBox(
            width: buttonWidth,
            height: buttonHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: canProceed
                    ? const LinearGradient(
                        colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                      )
                    : null,
                color: canProceed ? null : const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(data.sr(12)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(data.sr(12)),
                onTap: canProceed
                    ? () {
                        final mat = _selectedMaterial!;
                        Navigator.of(context).pushNamed(
                          AppRouter.homeOwnerWindowEstimateDetails,
                          arguments: {
                            'windowCount': _windowCount,
                            'materialType': mat,
                            if (mat == 'Aluminum') 'company': _selectedCompany!,
                            if (mat == 'UPVC')
                              'materialOrigin': _selectedOrigin!,
                            'estimateName':
                                _estimateNameController.text.trim(),
                            'folderIconCodePoint':
                                _selectedFolderIcon.codePoint,
                          },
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(14)),
      child: Container(
        height: data.sy(88).clamp(82.0, 90.0),
        padding: EdgeInsets.symmetric(vertical: data.sy(8)),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF0F5F3) : Colors.transparent,
          borderRadius: BorderRadius.circular(data.sr(14)),
          border: Border.all(
            color: selected ? const Color(0xFF4C8F70) : const Color(0xFFD7D7D7),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: const Color(0xFF646464),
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
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        width: data.sr(36).clamp(34.0, 36.0),
        height: data.sr(36).clamp(34.0, 36.0),
        decoration: BoxDecoration(
          color: enabled ? Colors.white : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(data.sr(8)),
          border: Border.all(
            color: enabled
                ? const Color(0x1A000000)
                : const Color(0x0D000000),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: enabled
                  ? const Color(0xFF0A0A0A)
                  : const Color(0xFF9CA3AF),
              fontSize: data.sp(18).clamp(16.0, 18.0),
              fontWeight: FontWeight.w500,
            ),
          ),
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
    final inactiveColor = const Color(0xFFD9D9D9);
    return SizedBox(
      width: data.sx(129).clamp(112.0, 129.0),
      child: Row(
        children: [
          _FooterDot(active: activeStep >= 0, data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: inactiveColor,
            ),
          ),
          _FooterDot(active: activeStep >= 1, data: data),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: data.sx(4)),
              color: inactiveColor,
            ),
          ),
          _FooterDot(active: activeStep >= 2, data: data),
        ],
      ),
    );
  }
}

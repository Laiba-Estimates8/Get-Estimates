import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/aluminum_glass_color_options.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/home_owner/aluminum_company_options.dart';
import 'package:app/core/home_owner/upvc_material_origin_options.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/presentation/widgets/feet_text_input.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Window estimate glass type dropdown (matches pricing: tampered vs non-tampered).
const _kWindowGlassTypes = ['Non Tampered', 'Tampered'];

String _normalizeWindowGlassType(String raw) {
  final s = raw.trim();
  if (_kWindowGlassTypes.contains(s)) return s;
  final lower = s.toLowerCase();
  if (lower.contains('non') && lower.contains('tamper')) return 'Non Tampered';
  if (lower.contains('tamper') || lower == 'tempered') return 'Tampered';
  return 'Non Tampered';
}

class HomeOwnerWindowEstimateDetailsPage extends StatefulWidget {
  const HomeOwnerWindowEstimateDetailsPage({super.key});

  @override
  State<HomeOwnerWindowEstimateDetailsPage> createState() =>
      _HomeOwnerWindowEstimateDetailsPageState();
}

class _HomeOwnerWindowEstimateDetailsPageState
    extends State<HomeOwnerWindowEstimateDetailsPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _woodSwatchUrl =
      'https://www.figma.com/api/mcp/asset/8f1ac98c-37a1-4290-b270-2598affc21fb';

  int _selectedWindowIndex = 0;
  int _selectedGlazingIndex = 0;
  bool _isGeorgianBarEnabled = true;
  int? _selectedGeorgianBarDesignIndex;
  int _selectedFrameColorIndex = 0;
  int _selectedGlassColorIndex = 0;

  final _windowNameController = TextEditingController();
  final _widthController = TextEditingController(text: '0ft');
  final _heightController = TextEditingController(text: '0ft');
  final FocusNode _widthFocusNode = FocusNode();
  final FocusNode _heightFocusNode = FocusNode();

  String _selectedMaterialOrigin = kUpvcMaterialOriginOptions.first;
  String _selectedCompany = 'Chawla';
  String _selectedFrameWidth = '60mm';
  String _selectedGlassType = 'Non Tampered';
  String _selectedGlassThickness = '60mm';
  String _selectedGauge = '2.5mm';

  bool _didInitializeFromArgs = false;

  static const _upvcCompanyOptions = [
    'Yale',
    'Rehau',
    'Gealan',
    'Veka',
  ];

  List<String> get _effectiveCompanyOptions {
    return _selectedMaterial == 'Aluminum'
        ? kAluminumCompanyOptions
        : _upvcCompanyOptions;
  }

  static const _aluminumFrameWidthsSingle = ['95mm', '100mm'];
  static const _aluminumFrameWidthsDouble = ['100mm'];
  static const _aluminumGlassThicknessesSingle = ['6mm', '8mm'];
  static const _aluminumGlassThicknessesDouble = ['6mm + 6mm + 8mm Spacer'];

  static const _aluminumFrameColors = [
    'White',
    'Black',
    'Silver',
    'Champaign',
    'Wooden',
    'Texture',
    'Black Anodize',
    'Custom color',
  ];

  static const _aluminumGlassColors8mm = [
    'Clear',
    'Brown',
    'Green',
    'Blue',
    'Grey',
  ];

  List<String> get _effectiveFrameWidths {
    if (_selectedMaterial == 'Aluminum') {
      return _selectedGlazingIndex == 0
          ? _aluminumFrameWidthsSingle
          : _aluminumFrameWidthsDouble;
    }
    // UPVC and others all use standard widths for this page.
    return _frameWidths;
  }

  List<String> get _effectiveGlassThicknesses {
    if (_selectedMaterial == 'Aluminum') {
      return _selectedGlazingIndex == 0
          ? _aluminumGlassThicknessesSingle
          : _aluminumGlassThicknessesDouble;
    }
    if (_selectedMaterial == 'UPVC') {
      return _selectedGlazingIndex == 0
          ? ['6mm', '8mm']
          : ['6mm + 6mm + 10mm Spacer', '6mm + 8mm + 10mm Spacer'];
    }
    return _glassThicknesses;
  }

  List<String> get _effectiveGlassColorOptions {
    if (_selectedMaterial == 'Aluminum') {
      if (_selectedGlassThickness == '6mm') {
        return kAluminumGlassColors6mm;
      }
      if (_selectedGlassThickness == '8mm') {
        return _aluminumGlassColors8mm;
      }
      return kAluminumGlassColors6mm;
    }

    // UPVC uses defined material-dependent color palettes.
    if (_selectedMaterial == 'UPVC') {
      if (_selectedGlassThickness == '6mm' ||
          _selectedGlassThickness.startsWith('6mm + 6mm')) {
        return kAluminumGlassColors6mm;
      }
      if (_selectedGlassThickness == '8mm' ||
          _selectedGlassThickness.contains('8mm')) {
        return _aluminumGlassColors8mm;
      }
      return kAluminumGlassColors6mm;
    }

    return ['Clear', 'Brown', 'Grey', 'Wooden'];
  }

  List<String> get _effectiveFrameColorOptions {
    if (_selectedMaterial == 'Aluminum') return _aluminumFrameColors;
    return ['White', 'Black', 'Grey', 'Wooden'];
  }

  bool _isHydratingDraft = false;
  String _selectedMaterial = 'UPVC';
  late List<_WindowEstimateDraft> _windowDrafts;
  Set<String> _highlightMissing = <String>{};

  bool _isMissing(String key) => _highlightMissing.contains(key);

  void _recomputeMissingHighlights() {
    final missing = _missingRequiredFields().toSet();
    if (setEquals(missing, _highlightMissing)) return;
    setState(() => _highlightMissing = missing);
  }

  double? _parsePositiveNumber(String raw) {
    final cleaned = raw.trim().toLowerCase().replaceAll('ft', '');
    final match = RegExp(r'(\d+(\.\d+)?)').firstMatch(cleaned);
    final value = match == null ? null : double.tryParse(match.group(1)!);
    if (value == null || value <= 0) return null;
    return value;
  }

  List<String> _missingRequiredFields() {
    final missing = <String>[];

    if (_windowNameController.text.trim().isEmpty) {
      missing.add('Window Name');
    }
    if (_parsePositiveNumber(_widthController.text) == null) {
      missing.add('Width');
    }
    if (_parsePositiveNumber(_heightController.text) == null) {
      missing.add('Height');
    }

    // Select Glazing is always required; index is always set but keep guard.
    if (_selectedGlazingIndex != 0 && _selectedGlazingIndex != 1) {
      missing.add('Glazing');
    }

    // Double glaze: Georgian Bar design must be selected if enabled (UPVC & Aluminum).
    final isAluminumSelected = _selectedMaterial == 'Aluminum';
    if (_selectedGlazingIndex == 1) {
      if (_isGeorgianBarEnabled && _selectedGeorgianBarDesignIndex == null) {
        missing.add('Georgian Bar Design');
      }
    }

    // Other selects on this screen.
    if (_selectedFrameWidth.trim().isEmpty) missing.add('Frame Width');
    if (_selectedGlassType.trim().isEmpty) missing.add('Glass Type');
    if (_selectedGlassThickness.trim().isEmpty) missing.add('Glass Thickness');

    // Color selections are required; indices default to 0 but keep bounds check.
    if (_selectedFrameColorIndex < 0) missing.add('Frame Color');
    if (_selectedGlassColorIndex < 0) missing.add('Glass Color');

    // UPVC: material origin comes from the first screen or saved draft.
    final isUpvcSelected = _selectedMaterial == 'UPVC';
    if (isUpvcSelected && _selectedMaterialOrigin.trim().isEmpty) {
      missing.add('Material Origin');
    }

    // Aluminum: company required.
    if (isAluminumSelected && _selectedCompany.trim().isEmpty) {
      missing.add('Company');
    }

    // Aluminum: gauge size required (always set, but keep empty guard).
    if (isAluminumSelected && _selectedGauge.trim().isEmpty) {
      missing.add('Gauge Size');
    }

    return missing;
  }

  static const _frameWidths = ['60mm', '70mm', '80mm'];
  static const _glassTypes = _kWindowGlassTypes;
  static const _glassThicknesses = ['60mm', '50mm', '40mm'];

  @override
  void initState() {
    super.initState();
    _windowNameController.addListener(_onWindowNameChanged);
    _widthController.addListener(_persistActiveDraftFromInputs);
    _heightController.addListener(_persistActiveDraftFromInputs);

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

    _widthFocusNode.addListener(() {
      if (_widthFocusNode.hasFocus) selectNumeric(_widthController);
    });
    _heightFocusNode.addListener(() {
      if (_heightFocusNode.hasFocus) selectNumeric(_heightController);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitializeFromArgs) return;
    _didInitializeFromArgs = true;
    _initializeWindowDrafts();
  }

  void _initializeWindowDrafts() {
    final rawArgs = ModalRoute.of(context)?.settings.arguments;
    int requestedCount = 3;
    int selectedIndex = 0;
    List<Map<String, dynamic>>? incomingEstimates;
    String? companyFromRoute;
    String? materialOriginFromRoute;
    if (rawArgs is int) {
      requestedCount = rawArgs;
    } else {
      final args = RouteArgs.fromObject(rawArgs);
      final fromMap = RouteArgs.intValue(args, 'windowCount');
      if (fromMap != null) requestedCount = fromMap;
      final fromSelected = RouteArgs.intValue(args, 'selectedWindowIndex');
      if (fromSelected != null) selectedIndex = fromSelected;
      final fromEstimates = RouteArgs.list(args, 'windowEstimates');
      if (fromEstimates != null) {
        incomingEstimates = fromEstimates
            .whereType<Map<String, dynamic>>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
      final fromMaterial = RouteArgs.string(args, 'materialType');
      if (fromMaterial != null && fromMaterial.trim().isNotEmpty) {
        _selectedMaterial = fromMaterial.trim();
      }
      companyFromRoute = RouteArgs.string(args, 'company');
      materialOriginFromRoute = RouteArgs.string(args, 'materialOrigin');
    }
    final listCount = incomingEstimates?.length ?? 0;
    final safeRequestedCount = requestedCount < 1 ? 1 : requestedCount;
    final windowCount = safeRequestedCount > listCount
        ? safeRequestedCount
        : listCount;
    _windowDrafts = List.generate(windowCount, (index) {
      if (incomingEstimates != null && index < incomingEstimates.length) {
        return _WindowEstimateDraft.fromJson(incomingEstimates[index], index);
      }
      return _WindowEstimateDraft.defaults(index);
    });
    // Aluminum company is chosen on the prior screen; apply when not loading saved rows.
    if (incomingEstimates == null &&
        _selectedMaterial == 'Aluminum' &&
        companyFromRoute != null &&
        companyFromRoute.trim().isNotEmpty) {
      final raw = companyFromRoute.trim();
      final resolved = kAluminumCompanyOptions.contains(raw)
          ? raw
          : kAluminumCompanyOptions.first;
      _selectedCompany = resolved;
      for (final d in _windowDrafts) {
        d.company = resolved;
      }
    }
    // UPVC material origin is chosen on the prior screen.
    if (incomingEstimates == null &&
        _selectedMaterial == 'UPVC' &&
        materialOriginFromRoute != null &&
        materialOriginFromRoute.trim().isNotEmpty) {
      final resolved =
          normalizeUpvcMaterialOrigin(materialOriginFromRoute.trim());
      _selectedMaterialOrigin = resolved;
      for (final d in _windowDrafts) {
        d.materialOrigin = resolved;
      }
    }
    _selectedWindowIndex = selectedIndex
        .clamp(0, _windowDrafts.length - 1)
        .toInt();
    _loadDraftToInputs(_windowDrafts[_selectedWindowIndex]);
  }

  void _loadDraftToInputs(_WindowEstimateDraft draft) {
    _isHydratingDraft = true;
    _windowNameController.text = draft.windowName;
    _widthController.text = draft.width;
    _heightController.text = draft.height;
    _selectedGlazingIndex = draft.glazingIndex;
    _isGeorgianBarEnabled = draft.isGeorgianBarEnabled;
    _selectedGeorgianBarDesignIndex = draft.georgianBarDesignIndex;
    _selectedFrameColorIndex = draft.frameColorIndex;
    _selectedGlassColorIndex = draft.glassColorIndex;
    _selectedCompany = draft.company;
    _selectedMaterialOrigin = normalizeUpvcMaterialOrigin(draft.materialOrigin);
    _selectedFrameWidth = draft.frameWidth;
    _selectedGlassType = _normalizeWindowGlassType(draft.glassType);
    _selectedGlassThickness = draft.glassThickness;
    _selectedGauge = _selectedMaterial == 'Aluminum' ? draft.gauge : '2.5mm';
    _syncSelectedGaugeForGlazing();
    _isHydratingDraft = false;
  }

  void _persistActiveDraftFromInputs() {
    if (_isHydratingDraft || !_didInitializeFromArgs) return;
    final active = _windowDrafts[_selectedWindowIndex];
    active
      ..windowName = _windowNameController.text
      ..width = _widthController.text
      ..height = _heightController.text
      ..glazingIndex = _selectedGlazingIndex
      ..isGeorgianBarEnabled = _isGeorgianBarEnabled
      ..georgianBarDesignIndex = _selectedGeorgianBarDesignIndex
      ..company = _selectedCompany
      ..materialOrigin = _selectedMaterialOrigin
      ..frameColorIndex = _selectedFrameColorIndex
      ..glassColorIndex = _selectedGlassColorIndex
      ..frameWidth = _selectedFrameWidth
      ..glassType = _selectedGlassType
      ..glassThickness = _selectedGlassThickness
      ..gauge = _selectedGauge;
  }

  List<String> get _aluminumGaugeOptionsForSelectedGlaze {
    if (_selectedGlazingIndex == 1) {
      return const ['1.6mm', '2.0mm'];
    }
    return const ['0.9mm', '1.2mm', '1.6mm', '2.0mm'];
  }

  void _syncSelectedGaugeForGlazing() {
    if (_selectedMaterial == 'Aluminum') {
      final validGaugeOptions = _aluminumGaugeOptionsForSelectedGlaze;
      if (!validGaugeOptions.contains(_selectedGauge)) {
        _selectedGauge = validGaugeOptions.first;
      }
    } else {
      _selectedGauge = '2.5mm';
      if (!kUpvcMaterialOriginOptions.contains(_selectedMaterialOrigin)) {
        _selectedMaterialOrigin = kUpvcMaterialOriginOptions.first;
      }
    }

    if (!_effectiveCompanyOptions.contains(_selectedCompany)) {
      final options = _effectiveCompanyOptions;
      if (options.isNotEmpty) {
        _selectedCompany = options.first;
      }
    }

    if (!_effectiveFrameWidths.contains(_selectedFrameWidth)) {
      _selectedFrameWidth = _effectiveFrameWidths.first;
    }
    if (!_effectiveGlassThicknesses.contains(_selectedGlassThickness)) {
      _selectedGlassThickness = _effectiveGlassThicknesses.first;
    }
    if (_selectedGlassColorIndex >= _effectiveGlassColorOptions.length) {
      _selectedGlassColorIndex = 0;
    }
    _selectedGlassType = _normalizeWindowGlassType(_selectedGlassType);
  }

  void _onWindowNameChanged() {
    _persistActiveDraftFromInputs();
    if (!mounted || _isHydratingDraft || !_didInitializeFromArgs) return;
    setState(() {});
  }

  void _selectWindowFolder(int index) {
    if (index == _selectedWindowIndex) return;
    _persistActiveDraftFromInputs();
    setState(() {
      _selectedWindowIndex = index;
      _loadDraftToInputs(_windowDrafts[index]);
    });
  }

  void _addWindowFolder() {
    _persistActiveDraftFromInputs();
    setState(() {
      final newIndex = _windowDrafts.length;
      _windowDrafts.add(_WindowEstimateDraft.defaults(newIndex));
      _selectedWindowIndex = newIndex;
      _loadDraftToInputs(_windowDrafts[newIndex]);
    });
  }

  void _updateActiveDraft(VoidCallback mutation) {
    setState(() {
      mutation();
      _persistActiveDraftFromInputs();
    });
  }

  @override
  void dispose() {
    _windowNameController.removeListener(_onWindowNameChanged);
    _widthController.removeListener(_persistActiveDraftFromInputs);
    _heightController.removeListener(_persistActiveDraftFromInputs);
    _windowNameController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _widthFocusNode.dispose();
    _heightFocusNode.dispose();
    super.dispose();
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
                footerHeight + data.sy(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(96)),
                  _buildWindowTabs(data),
                  SizedBox(height: data.sy(16)),
                  _buildWindowNameAndDimensionsCard(data),
                  SizedBox(height: data.sy(16)),
                  _buildGlazingCard(data),
                  SizedBox(height: data.sy(16)),
                  _buildAestheticsCard(data),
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
                  final url =
                      (data?['app_pictures']?['homeowner']?['window_estimate_header_image']?['imageUrl'])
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
          child: Container(
            decoration: const BoxDecoration(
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
      for (int index = 0; index < _windowDrafts.length; index++) ...[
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
    final draftName = _windowDrafts[index].windowName.trim();
    final tabLabel = draftName.isEmpty ? 'Window ${index + 1}' : draftName;
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: () => _selectWindowFolder(index),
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
                tabLabel,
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
                'Window ${_windowDrafts.length + 1}',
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

  Widget _buildWindowNameAndDimensionsCard(ResponsivePageData data) {
    return _SectionCard(
      data: data,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(data, 'Window Name'),
          SizedBox(height: data.sy(16)),
          _outlinedField(
            data,
            _windowNameController,
            'e.g., Bedroom Window',
            fieldKey: 'Window Name',
          ),
          if (_isMissing('Window Name')) ...[
            SizedBox(height: data.sy(6)),
            _inlineError(data, 'Window Name is required'),
          ],
          SizedBox(height: data.sy(16)),
          _heading(data, 'Enter Window Dimensions'),
          SizedBox(height: data.sy(16)),
          _label(data, 'Width'),
          SizedBox(height: data.sy(8)),
          _outlinedField(data, _widthController, '0ft', fieldKey: 'Width'),
          if (_isMissing('Width')) ...[
            SizedBox(height: data.sy(6)),
            _inlineError(data, 'Width is required'),
          ],
          SizedBox(height: data.sy(16)),
          _label(data, 'Height'),
          SizedBox(height: data.sy(8)),
          _outlinedField(data, _heightController, '0ft', fieldKey: 'Height'),
          if (_isMissing('Height')) ...[
            SizedBox(height: data.sy(6)),
            _inlineError(data, 'Height is required'),
          ],
        ],
      ),
    );
  }

  Widget _buildGlazingCard(ResponsivePageData data) {
    final isAluminumSelected = _selectedMaterial == 'Aluminum';
    return _SectionCard(
      data: data,
      borderRadius: BorderRadius.circular(data.sr(25)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(data, 'Select Glazing'),
          SizedBox(height: data.sy(16)),
          Row(
            children: [
              Expanded(
                child: _glazingTile(
                  data,
                  0,
                  'Single Glaze',
                  svgAsset: 'assets/images/SingleGlazeIcon.svg',
                  fallbackIcon: Icons.crop_16_9,
                ),
              ),
              SizedBox(width: data.sx(16)),
              Expanded(
                child: _glazingTile(
                  data,
                  1,
                  'Double Glaze',
                  svgAsset: 'assets/images/DoubleGlazeIcon.svg',
                  fallbackIcon: Icons.view_week,
                ),
              ),
            ],
          ),
          if (_selectedGlazingIndex == 1) ...[
            SizedBox(height: data.sy(16)),
            Row(
              children: [
                Expanded(child: _label(data, 'Georgian Bar Design')),
                _YesNoToggle(
                  data: data,
                  value: _isGeorgianBarEnabled,
                  onChanged: (value) =>
                      _updateActiveDraft(() => _isGeorgianBarEnabled = value),
                ),
              ],
            ),
            SizedBox(height: data.sy(8)),
            SizedBox(
              height: data.sy(56).clamp(54.0, 58.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  final selected = _selectedGeorgianBarDesignIndex == index;
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == 3 ? 0 : data.sx(8),
                    ),
                    child: InkWell(
                      onTap: _isGeorgianBarEnabled
                          ? () => _updateActiveDraft(
                              () => _selectedGeorgianBarDesignIndex = index,
                            )
                          : null,
                      borderRadius: BorderRadius.circular(data.sr(8)),
                      child: Opacity(
                        opacity: _isGeorgianBarEnabled ? 1 : 0.5,
                        child: Container(
                          width: data.sx(56).clamp(52.0, 58.0),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(data.sr(8)),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF4C8F70)
                                  : const Color(0xFFD7D7D7),
                            ),
                            boxShadow: selected
                                ? const [
                                    BoxShadow(
                                      color: Color(0x33000000),
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: _GeorgianBarPatternIcon(
                              data: data,
                              variant: index,
                              selected: selected,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
          if (_selectedGlazingIndex != 1) ...[
            SizedBox(height: data.sy(12)),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                ),
                borderRadius: BorderRadius.circular(data.sr(12)),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: data.sx(12),
                vertical: data.sy(8),
              ),
              child: Text(
                '* Georgian Bar design is only available in double glaze.*',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(10).clamp(9.0, 10.0),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
          if (isAluminumSelected) ...[
            SizedBox(height: data.sy(16)),
            _label(data, 'Guage Size'),
            SizedBox(height: data.sy(10)),
            _selectField(
              data,
              _selectedGauge,
              _aluminumGaugeOptionsForSelectedGlaze,
              (value) =>
                  setState(() => _selectedGauge = value ?? _selectedGauge),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAestheticsCard(ResponsivePageData data) {
    return _SectionCard(
      data: data,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(data, 'Aesthetics'),
          SizedBox(height: data.sy(16)),
          _label(data, 'Frame Width'),
          SizedBox(height: data.sy(8)),
          _selectField(data, _selectedFrameWidth, _effectiveFrameWidths, (
            value,
          ) {
            if (value == null) return;
            _updateActiveDraft(() => _selectedFrameWidth = value);
          }),
          SizedBox(height: data.sy(16)),
          _label(data, 'Frame Color'),
          SizedBox(height: data.sy(8)),
          _colorSwatches(
            data,
            _selectedFrameColorIndex.clamp(
              0,
              _effectiveFrameColorOptions.length - 1,
            ),
            (index) {
              _updateActiveDraft(() => _selectedFrameColorIndex = index);
            },
            labels: _effectiveFrameColorOptions,
          ),
          SizedBox(height: data.sy(16)),
          _label(data, 'Glass Type'),
          SizedBox(height: data.sy(8)),
          _selectField(data, _selectedGlassType, _glassTypes, (value) {
            if (value == null) return;
            _updateActiveDraft(() => _selectedGlassType = value);
          }),
          SizedBox(height: data.sy(16)),
          _label(data, 'Glass Color'),
          SizedBox(height: data.sy(8)),
          _colorSwatches(data, _selectedGlassColorIndex, (index) {
            _updateActiveDraft(() => _selectedGlassColorIndex = index);
          }, labels: _effectiveGlassColorOptions),
          SizedBox(height: data.sy(16)),
          _label(data, 'Glass Thickness'),
          SizedBox(height: data.sy(8)),
          _selectField(
            data,
            _selectedGlassThickness,
            _effectiveGlassThicknesses,
            (value) {
              if (value == null) return;
              _updateActiveDraft(() {
                _selectedGlassThickness = value;
                if (_selectedMaterial == 'Aluminum' &&
                    _selectedGlassColorIndex >=
                        _effectiveGlassColorOptions.length) {
                  _selectedGlassColorIndex = 0;
                }
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _colorSwatches(
    ResponsivePageData data,
    int selectedIndex,
    ValueChanged<int> onTap, {
    required List<String> labels,
  }) {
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
            onTap: () => onTap(index),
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
                      image: labels[index].toLowerCase().contains('wood')
                          ? DecorationImage(
                              image: NetworkImage(_woodSwatchUrl),
                              fit: BoxFit.cover,
                            )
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
          _ProgressStepper(data: data, activeStep: 1),
          const Spacer(),
          SizedBox(
            width: data.sx(155).clamp(140.0, 155.0),
            height: data.sy(46).clamp(42.0, 46.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                ),
                borderRadius: BorderRadius.circular(data.sr(12)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(data.sr(12)),
                onTap: () {
                  final missing = _missingRequiredFields();
                  if (missing.isNotEmpty) {
                    setState(() => _highlightMissing = missing.toSet());
                    return;
                  }
                  _persistActiveDraftFromInputs();
                  Navigator.of(context).pushNamed(
                    AppRouter.homeOwnerWindowEstimateType,
                    arguments: {
                      'windowEstimates': _windowDrafts
                          .map((draft) => draft.toJson())
                          .toList(),
                      'materialType': _selectedMaterial,
                    },
                  );
                },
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

  Widget _outlinedField(
    ResponsivePageData data,
    TextEditingController controller,
    String hint, {
    String? fieldKey,
  }) {
    final showError = fieldKey != null && _isMissing(fieldKey);
    return SizedBox(
      height: data.sy(49).clamp(46.0, 50.0),
      child: TextField(
        controller: controller,
        focusNode: controller == _widthController
            ? _widthFocusNode
            : controller == _heightController
            ? _heightFocusNode
            : null,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters:
            controller == _widthController || controller == _heightController
            ? const <TextInputFormatter>[FeetTextInputFormatter()]
            : null,
        style: TextStyle(
          color: const Color(0xFF646464),
          fontSize: data.sp(14).clamp(13.0, 14.0),
          fontWeight: FontWeight.w400,
        ),
        onChanged: (_) {
          _persistActiveDraftFromInputs();
          if (_highlightMissing.isNotEmpty) _recomputeMissingHighlights();
        },
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: const Color(0xFF646464),
            fontSize: data.sp(14).clamp(13.0, 14.0),
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: data.sx(23)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(data.sr(14)),
            borderSide: BorderSide(
              color: showError
                  ? const Color(0xFFD13E3E)
                  : const Color(0xFFD7D7D7),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(data.sr(14)),
            borderSide: BorderSide(
              color: showError
                  ? const Color(0xFFD13E3E)
                  : const Color(0xFF4A5565),
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(data.sr(14)),
            borderSide: const BorderSide(color: Color(0xFFD13E3E)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(data.sr(14)),
            borderSide: const BorderSide(color: Color(0xFFD13E3E)),
          ),
        ),
      ),
    );
  }

  Widget _inlineError(ResponsivePageData data, String text) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFFD13E3E),
        fontSize: data.sp(11).clamp(10.0, 11.0),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _selectField(
    ResponsivePageData data,
    String value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    final dropdownTheme = Theme.of(context).copyWith(
      canvasColor: Colors.white,
      highlightColor: const Color(0xFFEFF4F1),
      splashColor: Colors.transparent,
      hoverColor: const Color(0xFFF5F7F6),
      focusColor: const Color(0xFFEFF4F1),
    );
    return Theme(
      data: dropdownTheme,
      child: SizedBox(
        height: data.sy(49).clamp(46.0, 50.0),
        child: DropdownButtonFormField<String>(
          initialValue: value,
          onChanged: (newValue) {
            onChanged(newValue);
            _persistActiveDraftFromInputs();
          },
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF1F1F39),
          ),
          borderRadius: BorderRadius.circular(data.sr(12)),
          dropdownColor: Colors.white,
          style: TextStyle(
            color: const Color(0xFF646464),
            fontSize: data.sp(14).clamp(13.0, 14.0),
          ),
          decoration: InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: data.sx(23)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: const BorderSide(color: Color(0xFF4A5565)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: const BorderSide(color: Color(0xFF4A5565)),
            ),
          ),
          items: options
              .map(
                (item) =>
                    DropdownMenuItem<String>(value: item, child: Text(item)),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _glazingTile(
    ResponsivePageData data,
    int index,
    String label, {
    required IconData fallbackIcon,
    String? svgAsset,
  }) {
    final selected = _selectedGlazingIndex == index;
    return InkWell(
      onTap: () => _updateActiveDraft(() {
        _selectedGlazingIndex = index;
        _syncSelectedGaugeForGlazing();
      }),
      borderRadius: BorderRadius.circular(data.sr(12)),
      child: Container(
        height: data.sy(100).clamp(94.0, 104.0),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF0F5F3) : Colors.white,
          borderRadius: BorderRadius.circular(data.sr(12)),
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
                width: data.sr(28),
                height: data.sr(28),
                colorFilter: const ColorFilter.mode(
                  Color(0xFF4A5565),
                  BlendMode.srcIn,
                ),
                placeholderBuilder: (_) => Icon(
                  fallbackIcon,
                  color: const Color(0xFF4A5565),
                  size: data.sr(32),
                ),
              )
            else
              Icon(
                fallbackIcon,
                color: const Color(0xFF4A5565),
                size: data.sr(32),
              ),
            SizedBox(height: data.sy(8)),
            Text(
              label,
              style: TextStyle(
                color: const Color(0xFF4A5565),
                fontSize: data.sp(13).clamp(12.0, 13.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WindowEstimateDraft {
  _WindowEstimateDraft({
    required this.windowName,
    required this.width,
    required this.height,
    required this.glazingIndex,
    required this.isGeorgianBarEnabled,
    required this.georgianBarDesignIndex,
    required this.materialOrigin,
    required this.company,
    required this.frameWidth,
    required this.frameColorIndex,
    required this.glassType,
    required this.glassColorIndex,
    required this.glassThickness,
    required this.gauge,
  });

  factory _WindowEstimateDraft.defaults(int index) {
    return _WindowEstimateDraft(
      windowName: '',
      width: '0ft',
      height: '0ft',
      glazingIndex: 0,
      isGeorgianBarEnabled: true,
      georgianBarDesignIndex: null,
      materialOrigin: kUpvcMaterialOriginOptions.first,
      company: 'Chawla',
      frameWidth: '60mm',
      frameColorIndex: 0,
      glassType: 'Non Tampered',
      glassColorIndex: 0,
      glassThickness: '60mm',
      gauge: '2.5mm',
    );
  }

  factory _WindowEstimateDraft.fromJson(Map<String, dynamic> json, int index) {
    final defaults = _WindowEstimateDraft.defaults(index);
    return _WindowEstimateDraft(
      windowName: (json['window_name'] ?? defaults.windowName).toString(),
      width: (json['width'] ?? defaults.width).toString(),
      height: (json['height'] ?? defaults.height).toString(),
      glazingIndex: (json['glazing_index'] is int)
          ? json['glazing_index'] as int
          : defaults.glazingIndex,
      isGeorgianBarEnabled: (json['is_georgian_bar_enabled'] is bool)
          ? json['is_georgian_bar_enabled'] as bool
          : defaults.isGeorgianBarEnabled,
      georgianBarDesignIndex: (json['georgian_bar_design_index'] is int)
          ? json['georgian_bar_design_index'] as int
          : null,
      company: (json['company'] ?? defaults.company).toString(),
      frameWidth: (json['frame_width'] ?? defaults.frameWidth).toString(),
      materialOrigin: normalizeUpvcMaterialOrigin(
        (json['material_origin'] ?? defaults.materialOrigin).toString(),
      ),
      frameColorIndex: (json['frame_color_index'] is int)
          ? json['frame_color_index'] as int
          : defaults.frameColorIndex,
      glassType: _normalizeWindowGlassType(
        (json['glass_type'] ?? defaults.glassType).toString(),
      ),
      glassColorIndex: (json['glass_color_index'] is int)
          ? json['glass_color_index'] as int
          : defaults.glassColorIndex,
      glassThickness: (json['glass_thickness'] ?? defaults.glassThickness)
          .toString(),
      gauge: (json['gauge'] ?? defaults.gauge).toString(),
    );
  }

  String windowName;
  String width;
  String height;
  int glazingIndex;
  bool isGeorgianBarEnabled;
  int? georgianBarDesignIndex;
  String materialOrigin;
  String company;
  String frameWidth;
  int frameColorIndex;
  String glassType;
  int glassColorIndex;
  String glassThickness;
  String gauge;

  Map<String, dynamic> toJson() {
    return {
      'window_name': windowName,
      'width': width,
      'height': height,
      'glazing_index': glazingIndex,
      'is_georgian_bar_enabled': isGeorgianBarEnabled,
      'georgian_bar_design_index': georgianBarDesignIndex,
      'company': company,
      'material_origin': materialOrigin,
      'frame_width': frameWidth,
      'frame_color_index': frameColorIndex,
      'glass_type': glassType,
      'glass_color_index': glassColorIndex,
      'glass_thickness': glassThickness,
      'gauge': gauge,
    };
  }
}

class _GeorgianBarPatternIcon extends StatelessWidget {
  const _GeorgianBarPatternIcon({
    required this.data,
    required this.variant,
    required this.selected,
  });

  final ResponsivePageData data;
  final int variant;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final stroke = selected ? const Color(0xFF4C8F70) : const Color(0xFF4A5565);
    final lineThickness = data.sr(1.1).clamp(1.0, 1.2);
    final verticalLines = switch (variant) {
      0 => 1,
      1 => 2,
      2 => 1,
      _ => 2,
    };
    final horizontalLines = switch (variant) {
      0 => 1,
      1 => 2,
      2 => 2,
      _ => 1,
    };

    return SizedBox(
      width: data.sr(28).clamp(24.0, 28.0),
      height: data.sr(28).clamp(24.0, 28.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(data.sr(4)),
          border: Border.all(color: stroke, width: lineThickness),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (int i = 1; i <= verticalLines; i++)
              Align(
                alignment: Alignment(-1 + (2 * i / (verticalLines + 1)), 0),
                child: Container(width: lineThickness, color: stroke),
              ),
            for (int i = 1; i <= horizontalLines; i++)
              Align(
                alignment: Alignment(0, -1 + (2 * i / (horizontalLines + 1))),
                child: Container(height: lineThickness, color: stroke),
              ),
          ],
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.data,
    required this.child,
    this.borderRadius,
  });

  final ResponsivePageData data;
  final Widget child;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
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
        borderRadius: borderRadius ?? BorderRadius.circular(data.sr(25)),
        border: Border.all(color: const Color(0xFFD7D7D7)),
      ),
      child: child,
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

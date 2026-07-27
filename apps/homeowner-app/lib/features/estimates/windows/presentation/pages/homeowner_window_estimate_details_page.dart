import 'package:app/app/router/app_router.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/features/estimates/shared/domain/support/aluminum_glass_color_options.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/features/estimates/windows/presentation/support/window_estimate_new_tab_seed.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/estimates/shared/domain/support/aluminum_company_options.dart';
import 'package:app/features/estimates/shared/presentation/support/estimate_draft_support.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:app/features/estimates/shared/domain/support/upvc_material_origin_options.dart';
import 'package:app/features/estimates/windows/domain/support/window_mesh_option.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/widgets/homeowner_dropdown_field.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_progress_chrome_footer.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_next_button.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_progress_stepper.dart';
import 'package:app/shared/presentation/feet_inches_converter.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/presentation/feet_text_input_formatter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Window estimate glass type dropdown (matches pricing: tampered vs non-tampered).
const _kWindowGlassTypes = ['Non Tampered', 'Tampered'];

String _normalizeWindowGlassType(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return '';
  if (_kWindowGlassTypes.contains(s)) return s;
  final lower = s.toLowerCase();
  if (lower.contains('non') && lower.contains('tamper')) return 'Non Tampered';
  if (lower.contains('tamper') || lower == 'tempered') return 'Tampered';
  return 'Non Tampered';
}

bool _boolFromJson(dynamic raw) {
  if (raw is bool) return raw;
  final value = raw?.toString().trim().toLowerCase() ?? '';
  return value == 'true' || value == 'yes' || value == '1';
}

/// **Dims** step of the window estimate flow (per tab): precedes **Window style** →
/// **Inspiration gallery** → **Summary**.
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

  int _selectedWindowIndex = 0;
  int? _selectedGlazingIndex;
  bool _isGeorgianBarEnabled = true;
  int? _selectedGeorgianBarDesignIndex;
  bool _hasMesh = false;
  int _selectedFrameColorIndex = -1;
  int _selectedGlassColorIndex = -1;

  final _windowNameController = TextEditingController();
  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  final _widthFeetController = TextEditingController();
  final _widthInchesController = TextEditingController();
  final _heightFeetController = TextEditingController();
  final _heightInchesController = TextEditingController();
  final FocusNode _widthFocusNode = FocusNode();
  final FocusNode _heightFocusNode = FocusNode();

  String _selectedMaterialOrigin = '';
  String _selectedCompany = '';
  String _selectedGlassType = '';
  String _selectedGlassThickness = '';
  String _selectedGauge = '';

  bool _didInitializeFromArgs = false;
  String _flowEstimateName = '';
  String _flowFolderIconId = EstimateFolderIcons.defaultId;

  static const _upvcCompanyOptions = ['Yale', 'Rehau', 'Gealan', 'Veka'];

  List<String> get _effectiveCompanyOptions {
    return _selectedMaterial == 'Aluminum'
        ? kAluminumCompanyOptions
        : _upvcCompanyOptions;
  }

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

  List<String> get _effectiveGlassThicknesses {
    if (_selectedMaterial == 'Aluminum') {
      final g = _selectedGlazingIndex;
      if (g == null) return const <String>[];
      return g == 0
          ? _aluminumGlassThicknessesSingle
          : _aluminumGlassThicknessesDouble;
    }
    if (_selectedMaterial == 'UPVC') {
      final g = _selectedGlazingIndex;
      if (g == null) return const <String>[];
      return g == 0
          ? ['6mm', '8mm']
          : ['6mm + 6mm + 10mm Spacer', '6mm + 8mm + 10mm Spacer'];
    }
    return _glassThicknesses;
  }

  List<String> get _effectiveGlassColorOptions {
    if (_selectedMaterial == 'Aluminum') {
      if (_selectedGlassThickness.isEmpty) return kAluminumGlassColors6mm;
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
      if (_selectedGlassThickness.isEmpty) return kAluminumGlassColors6mm;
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
  String _selectedMaterial = 'Aluminum';
  late List<_WindowEstimateDraft> _windowDrafts;
  Set<String> _highlightMissing = <String>{};
  bool _isSavingRouteDraft = false;

  /// When opened from the type step for a secondary window, pop back with merged
  /// [windowEstimates] instead of pushing the type route again.
  bool _popToTypeWithEstimates = false;

  /// When opened from **summary** (dims for window 2+): primary action pops merged rows
  /// and signals the summary to push **Window type** → gallery → summary again.
  bool _dimsBridgeToType = false;
  bool _galleryFirstToSummary = false;
  bool _boardEstimateMode = false;
  String? _boardEstimateId;
  bool _showGalleryFirstAesthetics = false;
  String _galleryFirstDesignId = '';
  String _galleryFirstTitle = '';
  String? _galleryFirstPreviewImageAsset;
  List<String>? _galleryFirstPreviewImageAssets;

  /// Full rows from [windowEstimates] so [Navigator.pop] preserves keys not in
  /// [_WindowEstimateDraft.toJson] (e.g. inspiration preview, type ids).
  List<Map<String, dynamic>>? _incomingEstimatesSnapshot;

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

  void _syncSplitControllersFromMainValues() {
    final width = FeetInchesConverter.splitFromFeetText(_widthController.text);
    _widthFeetController.text = width.feet == 0 ? '' : '${width.feet}';
    _widthInchesController.text = width.inches == 0 ? '' : '${width.inches}';
    final height = FeetInchesConverter.splitFromFeetText(
      _heightController.text,
    );
    _heightFeetController.text = height.feet == 0 ? '' : '${height.feet}';
    _heightInchesController.text = height.inches == 0 ? '' : '${height.inches}';
  }

  void _updateMainDimensionFromSplit({required bool isWidth}) {
    final next = FeetInchesConverter.formatFeetText(
      feetText: isWidth
          ? _widthFeetController.text
          : _heightFeetController.text,
      inchesText: isWidth
          ? _widthInchesController.text
          : _heightInchesController.text,
    );
    final controller = isWidth ? _widthController : _heightController;
    if (controller.text == next) return;
    controller.text = next;
  }

  List<String> _missingForDraft(_WindowEstimateDraft d) {
    final missing = <String>[];

    if (_parsePositiveNumber(d.width) == null) missing.add('Width');
    if (_parsePositiveNumber(d.height) == null) missing.add('Height');

    final g = d.glazingIndex;
    if (g == null || (g != 0 && g != 1)) {
      missing.add('Glazing');
    }

    if (g == 1) {
      if (d.isGeorgianBarEnabled && d.georgianBarDesignIndex == null) {
        missing.add('Georgian Bar Design');
      }
    }

    if (g != null) {
      if (d.glassType.trim().isEmpty) missing.add('Glass Type');
      if (d.glassThickness.trim().isEmpty) missing.add('Glass Thickness');
      if (d.frameColorIndex < 0) missing.add('Frame Color');
      if (d.glassColorIndex < 0) missing.add('Glass Color');
    }

    final isUpvcSelected = _selectedMaterial == 'UPVC';
    if (isUpvcSelected && d.materialOrigin.trim().isEmpty) {
      missing.add('Material Origin');
    }

    final isAluminumSelected = _selectedMaterial == 'Aluminum';
    if (isAluminumSelected && d.company.trim().isEmpty) {
      missing.add('Company');
    }

    if (isAluminumSelected && d.gauge.trim().isEmpty) {
      missing.add('Gauge Size');
    }

    return missing;
  }

  /// When returning to the type/summary step, only require core fields for this
  /// window so each tab can be completed independently (shared material fields
  /// stay on the merged row from the snapshot).
  List<String> _missingForDraftPartialPop(_WindowEstimateDraft d) {
    final missing = <String>[];
    if (_parsePositiveNumber(d.width) == null) missing.add('Width');
    if (_parsePositiveNumber(d.height) == null) missing.add('Height');
    final g = d.glazingIndex;
    if (g == null || (g != 0 && g != 1)) {
      missing.add('Glazing');
    }
    if (g == 1) {
      if (d.isGeorgianBarEnabled && d.georgianBarDesignIndex == null) {
        missing.add('Georgian Bar Design');
      }
    }
    return missing;
  }

  List<String> _missingFieldsForActiveDetailsFlow(_WindowEstimateDraft d) {
    if (_popToTypeWithEstimates || _dimsBridgeToType) {
      return _missingForDraftPartialPop(d);
    }
    return _missingForDraft(d);
  }

  List<String> _missingRequiredFields() {
    _persistActiveDraftFromInputs();
    return _missingFieldsForActiveDetailsFlow(
      _windowDrafts[_selectedWindowIndex],
    );
  }

  bool _allWindowsComplete() {
    if (!_didInitializeFromArgs) return false;
    _persistActiveDraftFromInputs();
    for (final d in _windowDrafts) {
      if (_missingForDraft(d).isNotEmpty) return false;
    }
    return true;
  }

  bool _allWindowDimensionsComplete() {
    if (!_didInitializeFromArgs) return false;
    _persistActiveDraftFromInputs();
    return _windowDrafts.every(
      (draft) =>
          _parsePositiveNumber(draft.width) != null &&
          _parsePositiveNumber(draft.height) != null,
    );
  }

  static const _glassTypes = _kWindowGlassTypes;
  static const _glassThicknesses = ['60mm', '50mm', '40mm'];

  @override
  void initState() {
    super.initState();
    _windowNameController.addListener(_onWindowNameChanged);
    _widthController.addListener(_onDimensionOrNameChanged);
    _heightController.addListener(_onDimensionOrNameChanged);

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
    if (rawArgs is int) {
      requestedCount = rawArgs;
    } else {
      final args = RouteArgs.fromObject(rawArgs);
      _popToTypeWithEstimates =
          RouteArgs.boolValue(args, 'popToTypeWithEstimates') ?? false;
      _dimsBridgeToType =
          RouteArgs.boolValue(args, 'dimsBridgeToType') ?? false;
      _galleryFirstToSummary =
          RouteArgs.boolValue(args, 'galleryFirstToSummary') ?? false;
      _showGalleryFirstAesthetics =
          RouteArgs.boolValue(args, 'startAtAesthetics') ??
          RouteArgs.boolValue(args, 'showGalleryFirstAesthetics') ??
          false;
      _boardEstimateMode =
          RouteArgs.boolValue(args, 'boardEstimateMode') ?? false;
      _boardEstimateId = RouteArgs.string(args, 'boardEstimateId');
      final fromMap = RouteArgs.intValue(args, 'windowCount');
      if (fromMap != null) requestedCount = fromMap;
      final fromSelected = RouteArgs.intValue(args, 'selectedWindowIndex');
      if (fromSelected != null) selectedIndex = fromSelected;
      final fromEstimates = RouteArgs.list(args, 'windowEstimates');
      if (fromEstimates != null) {
        incomingEstimates = fromEstimates
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
      // The production Windows flow is Aluminum-only. Keep accepting legacy
      // rows below for read compatibility, but never create a new uPVC route.
      _selectedMaterial = 'Aluminum';
      companyFromRoute = RouteArgs.string(args, 'company');
      final en = RouteArgs.string(args, 'estimateName');
      if (en != null && en.trim().isNotEmpty) {
        _flowEstimateName = en.trim();
      }
      _flowFolderIconId = EstimateFolderIcons.resolvedIdFromArgumentsMap(args);
      _galleryFirstDesignId = RouteArgs.string(args, 'designId') ?? '';
      _galleryFirstTitle = RouteArgs.string(args, 'title') ?? '';
      _galleryFirstPreviewImageAsset = RouteArgs.string(
        args,
        'previewImageAsset',
      );
      _galleryFirstPreviewImageAssets = RouteArgs.stringList(
        args,
        'previewImageAssets',
      );
    }
    if (!_galleryFirstToSummary) {
      _showGalleryFirstAesthetics = false;
    }
    _incomingEstimatesSnapshot = incomingEstimates
        ?.map((row) => Map<String, dynamic>.from(row))
        .toList();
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
    if (incomingEstimates == null && _selectedMaterial == 'Aluminum') {
      final anyCompany = _windowDrafts.any((d) => d.company.trim().isNotEmpty);
      if (!anyCompany) {
        final fallback = kAluminumCompanyOptions.first;
        _selectedCompany = fallback;
        for (final d in _windowDrafts) {
          d.company = fallback;
        }
      }
    }
    _selectedWindowIndex = selectedIndex
        .clamp(0, _windowDrafts.length - 1)
        .toInt();
    _loadDraftToInputs(_windowDrafts[_selectedWindowIndex]);
    _saveFlowDraft();
  }

  void _mergeDraftJsonOntoEstimateRow(
    Map<String, dynamic> base,
    Map<String, dynamic> patch,
  ) {
    for (final e in patch.entries) {
      final k = e.key;
      final v = e.value;
      if (v is String && v.trim().isEmpty) {
        final b = base[k];
        if (b != null && b.toString().trim().isNotEmpty) continue;
      }
      if (k == 'glazing_index' && v is int && v < 0) {
        final bg = base[k];
        if (bg is int && (bg == 0 || bg == 1)) continue;
      }
      if ((k == 'frame_color_index' || k == 'glass_color_index') &&
          v is int &&
          v < 0) {
        final b = base[k];
        if (b is int && b >= 0) continue;
      }
      base[k] = v;
    }
  }

  List<Map<String, dynamic>> _mergedEstimatesForPop() {
    _persistActiveDraftFromInputs();
    final snap = _incomingEstimatesSnapshot;
    final n = _windowDrafts.length;
    final out = <Map<String, dynamic>>[];
    for (int i = 0; i < n; i++) {
      final base = Map<String, dynamic>.from(
        snap != null && i < snap.length ? snap[i] : <String, dynamic>{},
      );
      _mergeDraftJsonOntoEstimateRow(base, _windowDrafts[i].toJson());
      normalizeWindowEstimateGeorgianFields(base);
      out.add(base);
    }
    return out;
  }

  void _popToCallerWithEstimates() {
    Navigator.of(
      context,
    ).pop(<String, dynamic>{'windowEstimates': _mergedEstimatesForPop()});
  }

  void _loadDraftToInputs(_WindowEstimateDraft draft) {
    _isHydratingDraft = true;
    _windowNameController.text = draft.windowName;
    _widthController.text = draft.width;
    _heightController.text = draft.height;
    _syncSplitControllersFromMainValues();
    _selectedGlazingIndex = draft.glazingIndex;
    _isGeorgianBarEnabled = draft.isGeorgianBarEnabled;
    _selectedGeorgianBarDesignIndex = draft.georgianBarDesignIndex;
    _hasMesh = draft.windowTypeId == 'fixed_window' ? false : draft.hasMesh;
    _selectedFrameColorIndex = draft.frameColorIndex;
    _selectedGlassColorIndex = draft.glassColorIndex;
    _selectedCompany = draft.company;
    _selectedMaterialOrigin = normalizeUpvcMaterialOrigin(draft.materialOrigin);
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
      ..hasMesh = _hasMesh
      ..company = _selectedCompany
      ..materialOrigin = _selectedMaterialOrigin
      ..frameColorIndex = _selectedFrameColorIndex
      ..glassColorIndex = _selectedGlassColorIndex
      ..glassType = _selectedGlassType
      ..glassThickness = _selectedGlassThickness
      ..gauge = _selectedGauge;
    _saveFlowDraft();
  }

  Future<void> _saveFlowDraft() async {
    if (_boardEstimateMode || !_didInitializeFromArgs || _isSavingRouteDraft) {
      return;
    }
    _isSavingRouteDraft = true;
    final payload = <String, dynamic>{
      'materialType': _selectedMaterial,
      'windowCount': _windowDrafts.length,
      'selectedWindowIndex': _selectedWindowIndex,
      'windowEstimates': _windowDrafts.map((draft) => draft.toJson()).toList(),
      if (_flowEstimateName.isNotEmpty) 'estimateName': _flowEstimateName,
      'folderIconId': _flowFolderIconId,
    };
    if (_selectedMaterial == 'Aluminum' && _selectedCompany.trim().isNotEmpty) {
      payload['company'] = _selectedCompany.trim();
    }
    if (_selectedMaterial == 'UPVC' &&
        _selectedMaterialOrigin.trim().isNotEmpty) {
      payload['materialOrigin'] = _selectedMaterialOrigin.trim();
    }
    try {
      await HomeownerEstimateFeatureAccess.saveDraft(
        draftId: EstimateDraftFlowTypes.windows,
        flowType: EstimateDraftFlowTypes.windows,
        draftKey: EstimateDraftKeys.latest,
        payload: payload,
      );
    } finally {
      _isSavingRouteDraft = false;
    }
  }

  List<String> get _aluminumGaugeOptionsForSelectedGlaze {
    if (_selectedGlazingIndex == 1) {
      return const ['1.6mm', '2.0mm'];
    }
    return const ['0.9mm', '1.2mm', '1.6mm', '2.0mm'];
  }

  void _syncSelectedGaugeForGlazing() {
    if (_selectedGlazingIndex == null) return;

    if (_selectedMaterial == 'Aluminum') {
      final validGaugeOptions = _aluminumGaugeOptionsForSelectedGlaze;
      if (_selectedGauge.isNotEmpty &&
          !validGaugeOptions.contains(_selectedGauge)) {
        _selectedGauge = '';
      }
    } else {
      _selectedGauge = '2.5mm';
      if (_selectedMaterialOrigin.isNotEmpty &&
          !kUpvcMaterialOriginOptions.contains(_selectedMaterialOrigin)) {
        _selectedMaterialOrigin = normalizeUpvcMaterialOrigin(
          _selectedMaterialOrigin,
        );
      }
    }

    if (_selectedCompany.isNotEmpty &&
        !_effectiveCompanyOptions.contains(_selectedCompany)) {
      _selectedCompany = '';
    }

    if (_selectedGlassThickness.isNotEmpty &&
        !_effectiveGlassThicknesses.contains(_selectedGlassThickness)) {
      _selectedGlassThickness = '';
    }
    if (_selectedFrameColorIndex >= _effectiveFrameColorOptions.length) {
      _selectedFrameColorIndex = -1;
    }
    if (_selectedGlassColorIndex >= _effectiveGlassColorOptions.length) {
      _selectedGlassColorIndex = -1;
    }
    if (_selectedGlassType.isNotEmpty) {
      _selectedGlassType = _normalizeWindowGlassType(_selectedGlassType);
    }
  }

  void _onWindowNameChanged() {
    _persistActiveDraftFromInputs();
    if (!mounted || _isHydratingDraft || !_didInitializeFromArgs) return;
    setState(() {});
  }

  void _onDimensionOrNameChanged() {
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
      final d = _WindowEstimateDraft.defaults(newIndex);
      if (_windowDrafts.isNotEmpty) {
        final base = _windowDrafts.first;
        d.company = base.company;
        d.materialOrigin = base.materialOrigin;
      }
      _windowDrafts.add(d);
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
    _widthController.removeListener(_onDimensionOrNameChanged);
    _heightController.removeListener(_onDimensionOrNameChanged);
    _windowNameController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _widthFeetController.dispose();
    _widthInchesController.dispose();
    _heightFeetController.dispose();
    _heightInchesController.dispose();
    _widthFocusNode.dispose();
    _heightFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !(_popToTypeWithEstimates || _dimsBridgeToType),
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_popToTypeWithEstimates) {
          _popToCallerWithEstimates();
          return;
        }
        if (_dimsBridgeToType) {
          Navigator.of(
            context,
          ).pop(<String, dynamic>{'windowEstimates': _mergedEstimatesForPop()});
        }
      },
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBackground
            : const Color(0xFFF0F5F3),
        statusBarForegroundColor:
            Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black,
        resizeToAvoidBottomInset: true,
        builder: (context, data) {
          return Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  homeOwnerTabletInset(data),
                  data.sy(59),
                  homeOwnerTabletInset(data),
                  data.stackedProgressChromeContentBottomPad(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTopBar(data),
                    SizedBox(height: data.sy(24)),
                    _buildWindowTabs(data),
                    SizedBox(height: data.sy(16)),
                    if (!_galleryFirstToSummary || !_showGalleryFirstAesthetics)
                      _buildWindowNameAndDimensionsCard(data),
                    if (!_galleryFirstToSummary) SizedBox(height: data.sy(16)),
                    if (!_galleryFirstToSummary ||
                        _showGalleryFirstAesthetics) ...[
                      _buildGlazingCard(data),
                      SizedBox(height: data.sy(16)),
                      _buildAestheticsCard(data),
                    ],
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
      ),
    );
  }

  Widget _buildTopBar(ResponsivePageData data) {
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: _galleryFirstToSummary
          ? (_showGalleryFirstAesthetics
                ? 'Window Aesthetics'
                : 'Window Dimensions')
          : 'Window Estimate',
      onBack: () {
        if (_galleryFirstToSummary && _showGalleryFirstAesthetics) {
          setState(() => _showGalleryFirstAesthetics = false);
          return;
        }
        if (_popToTypeWithEstimates) {
          _popToCallerWithEstimates();
        } else if (_dimsBridgeToType) {
          Navigator.of(
            context,
          ).pop(<String, dynamic>{'windowEstimates': _mergedEstimatesForPop()});
        } else {
          Navigator.of(context).pop();
        }
      },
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
      if (!_galleryFirstToSummary) ...[
        SizedBox(width: data.sx(12)),
        _buildAddWindowTab(data),
      ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
            color: selected
                ? null
                : (isDark ? AppColors.darkSurface : Colors.white).withValues(
                    alpha: isDark ? 0.96 : 0.72,
                  ),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : (isDark ? AppColors.darkBorder : Colors.white).withValues(
                      alpha: isDark ? 1 : 0.6,
                    ),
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
                  color: selected
                      ? Colors.white
                      : (isDark ? AppColors.darkText : const Color(0xFF4A5565)),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: _addWindowFolder,
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          decoration: BoxDecoration(
            color: (isDark ? AppColors.darkSurface : Colors.white).withValues(
              alpha: isDark ? 0.96 : 0.72,
            ),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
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
                  color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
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
          _outlinedField(data, _windowNameController, 'e.g., Bedroom 2'),
          SizedBox(height: data.sy(16)),
          _heading(data, 'Enter Window Dimensions'),
          SizedBox(height: data.sy(16)),
          Text(
            'Enter dimensions in feet and inches',
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkText
                  : const Color(0xFF4A5565),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(12)),
          _label(data, 'Width'),
          SizedBox(height: data.sy(8)),
          _outlinedField(
            data,
            _widthController,
            '0ft',
            fieldKey: 'Width',
            feetController: _widthFeetController,
            inchesController: _widthInchesController,
            useFeetInchesEntry: false,
            onFeetInchesChanged: () =>
                _updateMainDimensionFromSplit(isWidth: true),
          ),
          if (_isMissing('Width')) ...[
            SizedBox(height: data.sy(6)),
            _inlineError(data, 'Width is required'),
          ],
          SizedBox(height: data.sy(16)),
          _label(data, 'Height'),
          SizedBox(height: data.sy(8)),
          _outlinedField(
            data,
            _heightController,
            '0ft',
            fieldKey: 'Height',
            feetController: _heightFeetController,
            inchesController: _heightInchesController,
            useFeetInchesEntry: false,
            onFeetInchesChanged: () =>
                _updateMainDimensionFromSplit(isWidth: false),
          ),
          if (_isMissing('Height')) ...[
            SizedBox(height: data.sy(6)),
            _inlineError(data, 'Height is required'),
          ],
        ],
      ),
    );
  }

  Widget _buildGlazingCard(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          if (_isMissing('Glazing')) ...[
            SizedBox(height: data.sy(6)),
            _inlineError(data, 'Please select single or double glazing'),
          ],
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
                            color: isDark
                                ? AppColors.darkSurfaceElevated
                                : Colors.white,
                            borderRadius: BorderRadius.circular(data.sr(8)),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF4C8F70)
                                  : (isDark
                                        ? AppColors.darkBorder
                                        : const Color(0xFFD7D7D7)),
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
            if (_isMissing('Georgian Bar Design')) ...[
              SizedBox(height: data.sy(6)),
              _inlineError(data, 'Georgian bar design is required'),
            ],
          ],
          if (_selectedGlazingIndex == 0) ...[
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
          if (isAluminumSelected && _selectedGlazingIndex != null) ...[
            SizedBox(height: data.sy(16)),
            _label(data, 'Aluminum Company'),
            SizedBox(height: data.sy(10)),
            _selectField(
              data,
              _selectedCompany,
              kAluminumCompanyOptions,
              (value) {
                if (value == null) return;
                _updateActiveDraft(() => _selectedCompany = value);
              },
              hint: 'Select aluminum company',
            ),
            if (_isMissing('Company')) ...[
              SizedBox(height: data.sy(6)),
              _inlineError(data, 'Aluminum company is required'),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildAestheticsCard(ResponsivePageData data) {
    final meshLabel = WindowMeshOption.labelForType(
      _windowDrafts[_selectedWindowIndex].windowTypeId,
    );
    return _SectionCard(
      data: data,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(data, 'Aesthetics'),
          SizedBox(height: data.sy(16)),
          if (_selectedGlazingIndex == null)
            Text(
              'Select glazing above to fill these options.',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkMutedText
                    : const Color(0xFF646464),
                fontSize: data.sp(13).clamp(12.0, 13.0),
                fontWeight: FontWeight.w400,
              ),
            )
          else ...[
            _label(data, 'Gauge Size'),
            SizedBox(height: data.sy(8)),
            _selectField(
              data,
              _selectedGauge,
              _aluminumGaugeOptionsForSelectedGlaze,
              (value) {
                if (value == null) return;
                _updateActiveDraft(() => _selectedGauge = value);
              },
              hint: 'Select gauge size',
            ),
            if (_isMissing('Gauge Size')) ...[
              SizedBox(height: data.sy(6)),
              _inlineError(data, 'Gauge size is required'),
            ],
            SizedBox(height: data.sy(16)),
            if (meshLabel != null) ...[
              Row(
                children: [
                  Expanded(child: _label(data, meshLabel)),
                  _YesNoToggle(
                    data: data,
                    value: _hasMesh,
                    onChanged: (value) =>
                        _updateActiveDraft(() => _hasMesh = value),
                  ),
                ],
              ),
              SizedBox(height: data.sy(16)),
            ],
            _label(data, 'Frame Color'),
            SizedBox(height: data.sy(8)),
            _colorSwatches(data, _selectedFrameColorIndex, (index) {
              _updateActiveDraft(() => _selectedFrameColorIndex = index);
            }, labels: _effectiveFrameColorOptions),
            if (_isMissing('Frame Color')) ...[
              SizedBox(height: data.sy(6)),
              _inlineError(data, 'Frame color is required'),
            ],
            SizedBox(height: data.sy(16)),
            _label(data, 'Glass Type'),
            SizedBox(height: data.sy(8)),
            _selectField(data, _selectedGlassType, _glassTypes, (value) {
              if (value == null) return;
              _updateActiveDraft(() => _selectedGlassType = value);
            }, hint: 'Select glass type'),
            if (_isMissing('Glass Type')) ...[
              SizedBox(height: data.sy(6)),
              _inlineError(data, 'Glass type is required'),
            ],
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
                    _selectedGlassColorIndex = -1;
                  }
                });
              },
              hint: 'Select glass thickness',
            ),
            if (_isMissing('Glass Thickness')) ...[
              SizedBox(height: data.sy(6)),
              _inlineError(data, 'Glass thickness is required'),
            ],
            SizedBox(height: data.sy(16)),
            _label(data, 'Glass Color'),
            SizedBox(height: data.sy(8)),
            _colorSwatches(
              data,
              _selectedGlassColorIndex,
              (index) {
                _updateActiveDraft(() => _selectedGlassColorIndex = index);
              },
              labels: _effectiveGlassColorOptions,
              isGlassColor: true,
            ),
            if (_isMissing('Glass Color')) ...[
              SizedBox(height: data.sy(6)),
              _inlineError(data, 'Glass color is required'),
            ],
          ],
        ],
      ),
    );
  }

  Widget _colorSwatches(
    ResponsivePageData data,
    int selectedIndex,
    ValueChanged<int> onTap, {
    required List<String> labels,
    bool isGlassColor = false,
  }) {
    return SizedBox(
      height: data.sy(64).clamp(60.0, 68.0),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        itemCount: labels.length,
        separatorBuilder: (_, _) => SizedBox(width: data.sx(8)),
        itemBuilder: (context, index) {
          final isSelected = selectedIndex == index;
          final visual = _WindowSwatchVisual.forLabel(
            labels[index],
            isGlass: isGlassColor,
          );
          return InkWell(
            onTap: () => onTap(index),
            borderRadius: BorderRadius.circular(data.sr(6)),
            child: SizedBox(
              width: data.sx(72).clamp(68.0, 78.0),
              child: Column(
                children: [
                  Container(
                    height: data.sy(40).clamp(36.0, 42.0),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: visual.fallbackColor,
                      gradient: visual.gradient,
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
                    child: _WindowSwatchFinishOverlay(
                      visual: visual,
                      isGlass: isGlassColor,
                    ),
                  ),
                  SizedBox(height: data.sy(2)),
                  Text(
                    labels[index],
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkText
                          : Colors.black,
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
    _persistActiveDraftFromInputs();
    final isGalleryFirstDimensions =
        _galleryFirstToSummary && !_showGalleryFirstAesthetics;
    final isGalleryFirstAesthetics =
        _galleryFirstToSummary && _showGalleryFirstAesthetics;
    final activeDraft = _windowDrafts[_selectedWindowIndex];
    final canProceed = isGalleryFirstDimensions
        ? _allWindowDimensionsComplete()
        : isGalleryFirstAesthetics
        ? _missingForDraft(activeDraft).isEmpty
        : (_popToTypeWithEstimates || _dimsBridgeToType)
        ? _missingForDraftPartialPop(activeDraft).isEmpty
        : _allWindowsComplete();
    return HomeOwnerProgressChromeFooter(
      data: data,
      topGap: data.sy(10).clamp(8.0, 14.0),
      child: Row(
        children: [
          HomeOwnerWizardProgressStepper(
            data: data,
            currentStep: _galleryFirstToSummary && _showGalleryFirstAesthetics
                ? 2
                : 1,
          ),
          const Spacer(),
          HomeOwnerWizardNextButton(
            data: data,
            label: _popToTypeWithEstimates ? 'Done' : 'Next',
            enabled: canProceed,
            allowTapWhenVisuallyDisabled: true,
            onPressed: () {
              _persistActiveDraftFromInputs();
              if (isGalleryFirstDimensions) {
                if (!_allWindowDimensionsComplete()) {
                  final firstBad = _windowDrafts.indexWhere(
                    (draft) =>
                        _parsePositiveNumber(draft.width) == null ||
                        _parsePositiveNumber(draft.height) == null,
                  );
                  if (firstBad >= 0) {
                    final draft = _windowDrafts[firstBad];
                    setState(() {
                      _selectedWindowIndex = firstBad;
                      _loadDraftToInputs(draft);
                      _highlightMissing = {
                        if (_parsePositiveNumber(draft.width) == null) 'Width',
                        if (_parsePositiveNumber(draft.height) == null)
                          'Height',
                      };
                    });
                  }
                  return;
                }
                setState(() {
                  _showGalleryFirstAesthetics = true;
                  _highlightMissing.clear();
                });
                return;
              }
              if (_dimsBridgeToType) {
                final missing = _missingForDraftPartialPop(
                  _windowDrafts[_selectedWindowIndex],
                );
                if (missing.isNotEmpty) {
                  setState(() => _highlightMissing = missing.toSet());
                  return;
                }
                Navigator.of(context).pop(<String, dynamic>{
                  'windowEstimates': _mergedEstimatesForPop(),
                  'bridgeToWindowType': true,
                });
                return;
              }
              if (_popToTypeWithEstimates) {
                final missing = _missingForDraftPartialPop(
                  _windowDrafts[_selectedWindowIndex],
                );
                if (missing.isNotEmpty) {
                  setState(() => _highlightMissing = missing.toSet());
                  return;
                }
                _popToCallerWithEstimates();
                return;
              }
              if (_galleryFirstToSummary) {
                final missing = _missingForDraft(
                  _windowDrafts[_selectedWindowIndex],
                );
                if (missing.isNotEmpty) {
                  setState(() => _highlightMissing = missing.toSet());
                  return;
                }
                AppRouter.push(
                  context,
                  AppRouter.homeOwnerWindowEstimateSummary,
                  arguments: {
                    'designId': _boardEstimateId ?? _galleryFirstDesignId,
                    'title': _galleryFirstTitle.isNotEmpty
                        ? _galleryFirstTitle
                        : 'Window Design',
                    'windowEstimates': _mergedEstimatesForPop(),
                    if (_galleryFirstPreviewImageAsset != null &&
                        _galleryFirstPreviewImageAsset!.trim().isNotEmpty)
                      'previewImageAsset': _galleryFirstPreviewImageAsset!
                          .trim(),
                    if (_galleryFirstPreviewImageAssets != null &&
                        _galleryFirstPreviewImageAssets!.isNotEmpty)
                      'previewImageAssets': _galleryFirstPreviewImageAssets,
                    'materialType': _selectedMaterial,
                    'selectedWindowIndex': _selectedWindowIndex,
                    'folderIconId': _flowFolderIconId,
                    if (_boardEstimateMode) 'boardEstimateMode': true,
                  },
                );
                return;
              }
              if (!_allWindowsComplete()) {
                final firstBad = _windowDrafts.indexWhere(
                  (d) => _missingForDraft(d).isNotEmpty,
                );
                if (firstBad >= 0) {
                  setState(() {
                    _selectedWindowIndex = firstBad;
                    _loadDraftToInputs(_windowDrafts[firstBad]);
                    _highlightMissing = _missingForDraft(
                      _windowDrafts[firstBad],
                    ).toSet();
                  });
                }
                return;
              }
              AppRouter.push(
                context,
                AppRouter.homeOwnerWindowEstimateType,
                arguments: {
                  'windowEstimates': _windowDrafts
                      .map((draft) => draft.toJson())
                      .toList(),
                  'materialType': _selectedMaterial,
                  if (_flowEstimateName.isNotEmpty)
                    'estimateName': _flowEstimateName,
                  'folderIconId': _flowFolderIconId,
                  if (_boardEstimateMode) 'boardEstimateMode': true,
                  if (_boardEstimateId != null)
                    'boardEstimateId': _boardEstimateId,
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _heading(ResponsivePageData data, String text) {
    return Text(
      text,
      style: TextStyle(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkText
            : const Color(0xFF4A5565),
        fontSize: data.sp(16).clamp(14.0, 16.0),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _label(ResponsivePageData data, String text) {
    return Text(
      text,
      style: TextStyle(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkText
            : const Color(0xFF1F1F39),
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
    TextEditingController? feetController,
    TextEditingController? inchesController,
    bool useFeetInchesEntry = false,
    VoidCallback? onFeetInchesChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showError = fieldKey != null && _isMissing(fieldKey);
    if (!useFeetInchesEntry ||
        controller != _widthController && controller != _heightController) {
      return SizedBox(
        height: data.sy(49).clamp(46.0, 50.0),
        child: TextField(
          controller: controller,
          focusNode: controller == _widthController
              ? _widthFocusNode
              : controller == _heightController
              ? _heightFocusNode
              : null,
          scrollPadding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom + data.sy(24),
          ),
          keyboardType:
              controller == _widthController || controller == _heightController
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          inputFormatters:
              controller == _widthController || controller == _heightController
              ? const <TextInputFormatter>[FeetTextInputFormatter()]
              : null,
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF646464),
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
              color: isDark ? AppColors.darkMutedText : const Color(0xFF646464),
              fontSize: data.sp(14).clamp(13.0, 14.0),
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: data.sx(23)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: BorderSide(
                color: showError
                    ? const Color(0xFFD13E3E)
                    : (isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7)),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(14)),
              borderSide: BorderSide(
                color: showError
                    ? const Color(0xFFD13E3E)
                    : (isDark ? AppColors.darkText : const Color(0xFF4A5565)),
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
    return Row(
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
              onChanged: (_) {
                onFeetInchesChanged?.call();
                _persistActiveDraftFromInputs();
                if (_highlightMissing.isNotEmpty) _recomputeMissingHighlights();
              },
              decoration: InputDecoration(
                hintText: 'Feet',
                contentPadding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(data.sr(14)),
                  borderSide: BorderSide(
                    color: showError
                        ? const Color(0xFFD13E3E)
                        : (isDark
                              ? AppColors.darkBorder
                              : const Color(0xFFD7D7D7)),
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
    ValueChanged<String?> onChanged, {
    String hint = 'Select',
  }) {
    final effectiveValue = value.isEmpty || !options.contains(value)
        ? null
        : value;
    return HomeownerDropdownField<String>(
      key: ValueKey<String>('${effectiveValue ?? ''}__${options.join('|')}'),
      initialValue: effectiveValue,
      hintText: hint,
      onChanged: options.isEmpty
          ? null
          : (newValue) {
              onChanged(newValue);
              _persistActiveDraftFromInputs();
              if (_highlightMissing.isNotEmpty) {
                _recomputeMissingHighlights();
              }
              setState(() {});
            },
      items: options
          .map(
            (item) => DropdownMenuItem<String>(value: item, child: Text(item)),
          )
          .toList(),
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
        if (index == 0) {
          _isGeorgianBarEnabled = false;
          _selectedGeorgianBarDesignIndex = null;
        }
        _syncSelectedGaugeForGlazing();
      }),
      borderRadius: BorderRadius.circular(data.sr(12)),
      child: Container(
        height: data.sy(100).clamp(94.0, 104.0),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkSurface
              : (selected ? const Color(0xFFF0F5F3) : Colors.white),
          borderRadius: BorderRadius.circular(data.sr(12)),
          border: Border.all(
            color: selected
                ? const Color(0xFF4C8F70)
                : (Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkBorder
                      : const Color(0xFFD7D7D7)),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (svgAsset != null)
              EmbeddedSvgPicture.asset(
                svgAsset,
                width: data.sr(28),
                height: data.sr(28),
                colorFilter: ColorFilter.mode(
                  Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkText
                      : (selected
                            ? const Color(0xFF4C8F70)
                            : const Color(0xFF4A5565)),
                  BlendMode.srcIn,
                ),
                placeholderBuilder: (_) =>
                    SizedBox(width: data.sr(28), height: data.sr(28)),
              )
            else
              Icon(
                fallbackIcon,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF4A5565),
                size: data.sr(32),
              ),
            SizedBox(height: data.sy(8)),
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF4A5565),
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
    required this.windowTypeId,
    required this.width,
    required this.height,
    required this.glazingIndex,
    required this.isGeorgianBarEnabled,
    required this.georgianBarDesignIndex,
    required this.hasMesh,
    required this.materialOrigin,
    required this.company,
    required this.frameColorIndex,
    required this.glassType,
    required this.glassColorIndex,
    required this.glassThickness,
    required this.gauge,
  });

  factory _WindowEstimateDraft.defaults(int index) {
    return _WindowEstimateDraft(
      windowName: '',
      windowTypeId: '',
      width: '',
      height: '',
      glazingIndex: null,
      isGeorgianBarEnabled: false,
      georgianBarDesignIndex: null,
      hasMesh: false,
      materialOrigin: '',
      company: '',
      frameColorIndex: -1,
      glassType: '',
      glassColorIndex: -1,
      glassThickness: '',
      gauge: '',
    );
  }

  factory _WindowEstimateDraft.fromJson(Map<String, dynamic> json, int index) {
    final defaults = _WindowEstimateDraft.defaults(index);
    final rawGlazing = json['glazing_index'];
    final int? glazingIndex =
        (rawGlazing is int && (rawGlazing == 0 || rawGlazing == 1))
        ? rawGlazing
        : null;
    final rawGlass = (json['glass_type'] ?? '').toString().trim();
    var isGeorgianBar = (json['is_georgian_bar_enabled'] is bool)
        ? json['is_georgian_bar_enabled'] as bool
        : defaults.isGeorgianBarEnabled;
    var georgianDesign = (json['georgian_bar_design_index'] is int)
        ? json['georgian_bar_design_index'] as int
        : null;
    if (glazingIndex != 1) {
      isGeorgianBar = false;
      georgianDesign = null;
    }
    return _WindowEstimateDraft(
      windowName: (json['window_name'] ?? defaults.windowName).toString(),
      windowTypeId: (json['window_type_id'] ?? defaults.windowTypeId)
          .toString(),
      width: (json['width'] ?? defaults.width).toString(),
      height: (json['height'] ?? defaults.height).toString(),
      glazingIndex: glazingIndex,
      isGeorgianBarEnabled: isGeorgianBar,
      georgianBarDesignIndex: georgianDesign,
      hasMesh: _boolFromJson(json['has_mesh'] ?? json['mesh']),
      company: (json['company'] ?? defaults.company).toString(),
      materialOrigin: normalizeUpvcMaterialOrigin(
        (json['material_origin'] ?? '').toString(),
      ),
      frameColorIndex: (json['frame_color_index'] is int)
          ? json['frame_color_index'] as int
          : defaults.frameColorIndex,
      glassType: rawGlass.isEmpty ? '' : _normalizeWindowGlassType(rawGlass),
      glassColorIndex: (json['glass_color_index'] is int)
          ? json['glass_color_index'] as int
          : defaults.glassColorIndex,
      glassThickness: (json['glass_thickness'] ?? defaults.glassThickness)
          .toString(),
      gauge: (json['gauge'] ?? defaults.gauge).toString(),
    );
  }

  String windowName;
  String windowTypeId;
  String width;
  String height;
  int? glazingIndex;
  bool isGeorgianBarEnabled;
  int? georgianBarDesignIndex;
  bool hasMesh;
  String materialOrigin;
  String company;
  int frameColorIndex;
  String glassType;
  int glassColorIndex;
  String glassThickness;
  String gauge;

  Map<String, dynamic> toJson() {
    final isDouble = glazingIndex == 1;
    return {
      'window_name': windowName,
      'window_type_id': windowTypeId,
      'width': width,
      'height': height,
      'glazing_index': glazingIndex ?? -1,
      'is_georgian_bar_enabled': isDouble ? isGeorgianBarEnabled : false,
      'georgian_bar_design_index': (isDouble && isGeorgianBarEnabled)
          ? georgianBarDesignIndex
          : null,
      'has_mesh': windowTypeId == 'fixed_window' ? false : hasMesh,
      'company': company,
      'material_origin': materialOrigin,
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

class _WindowSwatchVisual {
  const _WindowSwatchVisual({
    required this.fallbackColor,
    required this.gradient,
    this.needsMetallicSheen = false,
    this.needsReflectiveGlass = false,
    this.needsWoodGrain = false,
  });

  final Color fallbackColor;
  final LinearGradient gradient;
  final bool needsMetallicSheen;
  final bool needsReflectiveGlass;
  final bool needsWoodGrain;

  static _WindowSwatchVisual forLabel(String label, {required bool isGlass}) {
    final key = label.trim().toLowerCase();
    if (isGlass) return _glass(label);
    if (key.contains('wood')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFFA45F25),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF7A3F18),
            Color(0xFFD48A38),
            Color(0xFF9A531E),
            Color(0xFF5C2D13),
          ],
        ),
        needsMetallicSheen: true,
        needsWoodGrain: true,
      );
    }
    if (key.contains('black')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFF111214),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A2B2D), Color(0xFF070809), Color(0xFF1C1D1F)],
        ),
        needsMetallicSheen: true,
      );
    }
    if (key.contains('silver') || key.contains('grey')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFFC4C7C7),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF0F1EF), Color(0xFFA9ADAE), Color(0xFFD7D9D8)],
        ),
        needsMetallicSheen: true,
      );
    }
    if (key.contains('champagne') || key.contains('champaign')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFFD7C8A6),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE8D8B8), Color(0xFFA79F8E), Color(0xFF756F63)],
        ),
        needsMetallicSheen: true,
      );
    }
    if (key.contains('texture')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFFB6B1AA),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD5D1C9), Color(0xFF8D8983), Color(0xFFE3DED5)],
        ),
        needsMetallicSheen: true,
      );
    }
    return const _WindowSwatchVisual(
      fallbackColor: Color(0xFFF2F4F1),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFFFF), Color(0xFFE6EAE8), Color(0xFFD9DEDC)],
      ),
    );
  }

  static _WindowSwatchVisual _glass(String label) {
    final key = label.trim().toLowerCase();
    if (key.contains('mercury') && key.contains('brown')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFF9B704B),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE5D9C8), Color(0xFF9B704B), Color(0xFF5F5147)],
        ),
        needsReflectiveGlass: true,
      );
    }
    if (key.contains('mercury') && key.contains('green')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFF5F8B76),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD9E7DF), Color(0xFF6F9F87), Color(0xFF4D675E)],
        ),
        needsReflectiveGlass: true,
      );
    }
    if (key.contains('mercury') && key.contains('blue')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFF64849A),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDDE8EF), Color(0xFF6E91A8), Color(0xFF485C6C)],
        ),
        needsReflectiveGlass: true,
      );
    }
    if (key.contains('mercury') || key.contains('grey')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFFBFC8CE),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF1F5F6), Color(0xFFBFC8CE), Color(0xFF7A8288)],
        ),
        needsReflectiveGlass: true,
      );
    }
    if (key.contains('brown')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFFA76535),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC78652), Color(0xFF9C5A2F), Color(0xFF6E432E)],
        ),
        needsReflectiveGlass: true,
      );
    }
    if (key.contains('green')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFF69A57A),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB7D2BE), Color(0xFF4E9868), Color(0xFF2F6849)],
        ),
        needsReflectiveGlass: true,
      );
    }
    if (key.contains('blue')) {
      return const _WindowSwatchVisual(
        fallbackColor: Color(0xFF6E97B3),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC8DAE5), Color(0xFF6E97B3), Color(0xFF3F6378)],
        ),
        needsReflectiveGlass: true,
      );
    }
    return const _WindowSwatchVisual(
      fallbackColor: Color(0xFFDDE8EE),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF8FCFF), Color(0xFFDDE8EE), Color(0xFFBFC8CE)],
      ),
      needsReflectiveGlass: true,
    );
  }
}

class _WindowSwatchFinishOverlay extends StatelessWidget {
  const _WindowSwatchFinishOverlay({
    required this.visual,
    required this.isGlass,
  });

  final _WindowSwatchVisual visual;
  final bool isGlass;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (visual.needsWoodGrain) CustomPaint(painter: _WoodGrainPainter()),
        if (visual.needsMetallicSheen || visual.needsReflectiveGlass)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const [0, 0.36, 0.5, 0.64, 1],
                colors: [
                  Colors.white.withValues(alpha: 0.00),
                  Colors.white.withValues(alpha: isGlass ? 0.12 : 0.08),
                  Colors.white.withValues(alpha: isGlass ? 0.46 : 0.28),
                  Colors.white.withValues(alpha: isGlass ? 0.10 : 0.06),
                  Colors.white.withValues(alpha: 0.00),
                ],
              ),
            ),
          ),
        if (isGlass)
          Align(
            alignment: Alignment.topLeft,
            child: FractionallySizedBox(
              widthFactor: 0.72,
              heightFactor: 0.44,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.38),
                      Colors.white.withValues(alpha: 0.08),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (visual.needsMetallicSheen && !isGlass)
          Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: 0.22,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.16),
                      Colors.black.withValues(alpha: 0.08),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _WoodGrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 0.9
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 8; i += 1) {
      final y = size.height * (0.12 + i * 0.105);
      final wave = size.height * 0.035;
      final path = Path()..moveTo(0, y);
      path.cubicTo(
        size.width * 0.24,
        y - wave,
        size.width * 0.44,
        y + wave,
        size.width * 0.68,
        y - wave * 0.35,
      );
      path.cubicTo(
        size.width * 0.82,
        y - wave * 0.65,
        size.width * 0.94,
        y + wave * 0.45,
        size.width,
        y,
      );
      canvas.drawPath(path.shift(const Offset(0, 0.7)), shadowPaint);
      canvas.drawPath(path, highlightPaint);
    }

    final knotPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final center = Offset(size.width * 0.68, size.height * 0.52);
    for (var i = 0; i < 3; i += 1) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size.width * (0.18 + i * 0.08),
          height: size.height * (0.13 + i * 0.06),
        ),
        knotPaint,
      );
    }

    final satinPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.12),
          Colors.transparent,
          Colors.black.withValues(alpha: 0.10),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, satinPaint);
  }

  @override
  bool shouldRepaint(covariant _WoodGrainPainter oldDelegate) => false;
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
        borderRadius: borderRadius ?? BorderRadius.circular(data.sr(25)),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
        ),
      ),
      child: child,
    );
  }
}

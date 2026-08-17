import 'package:app/app/router/app_router.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/features/estimates/shared/presentation/support/estimate_draft_support.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/shared/models/home_owner_category_map.dart';
import 'package:app/features/estimates/windows/presentation/support/window_estimate_new_tab_seed.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_progress_chrome_footer.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_next_button.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_wizard_progress_stepper.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

/// Per-window selections on the type step (each tab has its own draft).
class _WindowTypeDraft {
  _WindowTypeDraft.fresh()
    : windowTypeIndex = null,
      panelCount = 0,
      hasMesh = null;

  int? windowTypeIndex;
  int panelCount;
  bool? hasMesh;
}

/// **Window style** step (per tab): after **Dims**, before **Inspiration gallery** → **Summary**.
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
  String _materialType = 'Aluminum';
  String _estimateNameFromFlow = '';
  String _folderIconFromFlowId = EstimateFolderIcons.defaultId;
  List<String> _windowNames = const ['Window 1', 'Window 2', 'Window 3'];
  List<Map<String, dynamic>> _windowEstimatesForFlow = const [];
  bool _boardEstimateMode = false;
  String? _boardEstimateId;
  int _selectedWindowIndex = 0;
  final List<_WindowTypeDraft> _perWindowDrafts = [];
  bool _isSavingRouteDraft = false;

  _WindowTypeDraft get _d {
    assert(
      _perWindowDrafts.isNotEmpty,
      '_ensureDraftsLength must run before using window drafts',
    );
    final maxI = _perWindowDrafts.length - 1;
    return _perWindowDrafts[_selectedWindowIndex.clamp(0, maxI)];
  }

  void _ensureDraftsLength() {
    while (_perWindowDrafts.length < _windowNames.length) {
      _perWindowDrafts.add(_WindowTypeDraft.fresh());
    }
    if (_perWindowDrafts.length > _windowNames.length) {
      _perWindowDrafts.removeRange(
        _windowNames.length,
        _perWindowDrafts.length,
      );
    }
    if (_selectedWindowIndex >= _windowNames.length) {
      _selectedWindowIndex = _windowNames.length - 1;
    }
  }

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
    _boardEstimateMode =
        RouteArgs.boolValue(args, 'boardEstimateMode') ?? false;
    _boardEstimateId = RouteArgs.string(args, 'boardEstimateId');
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
    _ensureDraftsLength();
    _hydrateTypeDraftsFromFlowEstimates();
    final enFlow = RouteArgs.string(args, 'estimateName');
    if (enFlow != null && enFlow.trim().isNotEmpty) {
      _estimateNameFromFlow = enFlow.trim();
    }
    _folderIconFromFlowId = EstimateFolderIcons.resolvedIdFromArgumentsMap(
      args,
    );
    final selIdx = RouteArgs.intValue(args, 'selectedWindowIndex');
    if (selIdx != null && _windowNames.isNotEmpty) {
      _selectedWindowIndex = selIdx.clamp(0, _windowNames.length - 1);
    }
    _saveFlowDraft();
  }

  bool get _canProceedToGallery {
    final d = _d;
    if (d.windowTypeIndex == null) return false;
    if (d.panelCount < 1) return false;
    final t = d.windowTypeIndex!;
    if (t != 2 && d.hasMesh == null) return false;
    return true;
  }

  /// Sliding / hinged with 2 panels: mesh defaults to Yes (see product rules).
  void _applyMeshAutoWhenTwoPanels() {
    final t = _d.windowTypeIndex;
    if (t != 0 && t != 1) return;
    if (_d.panelCount == 2) {
      _d.hasMesh = true;
    }
  }

  /// Product rule: Sliding → 2 panels and mesh Yes (new selection or legacy rows).
  static void _applySlidingWindowDefaults(
    _WindowTypeDraft d, {
    int? savedPanelCount,
  }) {
    d.windowTypeIndex = 0;
    if (savedPanelCount != null && savedPanelCount >= 2) {
      d.panelCount = savedPanelCount;
    } else {
      d.panelCount = 2;
    }
    d.hasMesh = true;
  }

  static int? _windowTypeIndexFromFlowId(String? tid) {
    if (tid == null || tid.isEmpty) return null;
    final t = tid.toLowerCase();
    if (t.contains('sliding')) return 0;
    if (t.contains('hinge')) return 1;
    if (t.contains('fixed')) return 2;
    return null;
  }

  /// When reopening the step, align drafts with any `window_type_id` already on rows.
  void _hydrateTypeDraftsFromFlowEstimates() {
    _ensureDraftsLength();
    for (
      var i = 0;
      i < _windowEstimatesForFlow.length && i < _perWindowDrafts.length;
      i++
    ) {
      final m = _windowEstimatesForFlow[i];
      final idx = _windowTypeIndexFromFlowId(
        (m['window_type_id'] ?? '').toString(),
      );
      if (idx == null) continue;
      final d = _perWindowDrafts[i];
      d.windowTypeIndex = idx;
      final pcRaw = m['window_panel_count'];
      final savedPc = pcRaw is int ? pcRaw : int.tryParse('$pcRaw');
      final hm = m['has_mesh'];
      final savedMesh = hm is bool ? hm : null;
      if (idx == 0) {
        _applySlidingWindowDefaults(d, savedPanelCount: savedPc);
      } else if (idx == 1) {
        d.panelCount = (savedPc != null && savedPc >= 1) ? savedPc : 2;
        d.hasMesh = savedMesh ?? true;
      } else {
        d.hasMesh = false;
        d.panelCount = (savedPc != null && savedPc >= 1) ? savedPc : 1;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      statusBarForegroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
      builder: (context, data) {
        _ensureDraftsLength();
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
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(24)),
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

  Widget _buildTopBar(ResponsivePageData data) {
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'Window Estimate',
      onBack: () => Navigator.of(context).pop(),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = _windowNames[index].trim().isEmpty
        ? 'Window ${index + 1}'
        : _windowNames[index].trim();
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: () {
          _saveFlowDraft();
          _onWindowTabTap(index);
        },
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
                label,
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
                'Window ${_windowNames.length + 1}',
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

  /// Multi-window flow — each tab: **Dims → Window style (this page) → Inspiration gallery → Summary**.
  /// 1. Tabs after Window 1 open **Dims** (details); **Done** returns here with merged [windowEstimates].
  /// 2. On this screen, set **window type / mesh / panels** for the active tab.
  /// 3. **Next** → inspiration gallery → product → **summary** (gallery writes preview onto that row).
  void _onWindowTabTap(int index) {
    if (index >= 1) {
      _openDetailsForWindow(index);
      return;
    }
    setState(() => _selectedWindowIndex = index);
  }

  Future<void> _openDetailsForWindow(int index) async {
    if (!mounted) return;
    setState(() => _selectedWindowIndex = index);
    final merged = _windowEstimatesMergedWithTypeStep();
    if (merged.isEmpty) return;
    final safeIndex = index.clamp(0, merged.length - 1);
    final args = <String, dynamic>{
      'windowCount': merged.length,
      'windowEstimates': merged,
      'selectedWindowIndex': safeIndex,
      'materialType': _materialType,
      'popToTypeWithEstimates': true,
      if (_estimateNameFromFlow.isNotEmpty)
        'estimateName': _estimateNameFromFlow,
      'folderIconId': _folderIconFromFlowId,
      if (_boardEstimateMode) 'boardEstimateMode': true,
      if (_boardEstimateId != null) 'boardEstimateId': _boardEstimateId,
    };
    final row = merged[safeIndex];
    final c = (row['company'] ?? '').toString().trim();
    if (c.isNotEmpty) {
      args['company'] = c;
    } else {
      final first = merged.first;
      final fc = (first['company'] ?? '').toString().trim();
      if (fc.isNotEmpty) args['company'] = fc;
    }
    final mo = (row['material_origin'] ?? '').toString().trim();
    if (mo.isNotEmpty) {
      args['materialOrigin'] = mo;
    } else {
      final first = merged.first;
      final fmo = (first['material_origin'] ?? '').toString().trim();
      if (fmo.isNotEmpty) args['materialOrigin'] = fmo;
    }
    final result = await AppRouter.push(
      context,
      AppRouter.homeOwnerWindowEstimateDetails,
      arguments: args,
    );
    if (!mounted) return;
    if (result is Map) {
      final raw = result['windowEstimates'];
      if (raw is List) {
        _applyReturnedWindowEstimates(raw);
      }
    }
  }

  void _applyReturnedWindowEstimates(List<dynamic> list) {
    setState(() {
      final newFlow = List<Map<String, dynamic>>.from(_windowEstimatesForFlow);
      final newNames = List<String>.from(_windowNames);
      for (int i = 0; i < list.length; i++) {
        final incoming = list[i];
        if (incoming is! Map) continue;
        final patch = Map<String, dynamic>.from(incoming);
        while (newFlow.length <= i) {
          newFlow.add(_emptyWindowEstimate());
          newNames.add('Window ${newFlow.length}');
        }
        final old = Map<String, dynamic>.from(newFlow[i]);
        old.addAll(patch);
        newFlow[i] = old;
        final wn = (old['window_name'] ?? '').toString().trim();
        if (wn.isNotEmpty) newNames[i] = wn;
      }
      _windowEstimatesForFlow = newFlow;
      _windowNames = newNames;
      _ensureDraftsLength();
      _hydrateTypeDraftsFromFlowEstimates();
    });
    _saveFlowDraft();
  }

  /// Firestore / admin tags use `window_type:{id}` (see HomeownerCategoryModule).
  static String? _windowTypeIdForIndex(int? index) {
    if (index == null) return null;
    const ids = ['sliding_window', 'open_hinged_window', 'fixed_window'];
    if (index < 0 || index >= ids.length) return null;
    return ids[index];
  }

  void _addWindowFolder() {
    setState(() {
      final prevIndex = _windowEstimatesForFlow.isEmpty
          ? 0
          : _selectedWindowIndex.clamp(0, _windowEstimatesForFlow.length - 1);
      final newRow = _windowEstimatesForFlow.isEmpty
          ? Map<String, dynamic>.from(defaultEmptyWindowEstimateRow())
          : seedNewWindowRowFromReference(_windowEstimatesForFlow[prevIndex]);
      final nextIndex = _windowNames.length;
      _windowNames = List<String>.from(_windowNames)
        ..add('Window ${nextIndex + 1}');
      _windowEstimatesForFlow = List<Map<String, dynamic>>.from(
        _windowEstimatesForFlow,
      )..add(newRow);
      _selectedWindowIndex = nextIndex;
      _ensureDraftsLength();
      // New tab must complete Window style → Gallery → Summary again (no inherited type).
      _perWindowDrafts[_selectedWindowIndex] = _WindowTypeDraft.fresh();
    });
    _saveFlowDraft();
    _openDetailsForWindow(_selectedWindowIndex);
  }

  Map<String, dynamic> _emptyWindowEstimate() =>
      Map<String, dynamic>.from(defaultEmptyWindowEstimateRow());

  /// Embeds type-step fields into each window row for downstream summary pricing.
  List<Map<String, dynamic>> _windowEstimatesMergedWithTypeStep() {
    _ensureDraftsLength();
    final list = <Map<String, dynamic>>[];
    for (int i = 0; i < _windowNames.length; i++) {
      final m = i < _windowEstimatesForFlow.length
          ? Map<String, dynamic>.from(_windowEstimatesForFlow[i])
          : _emptyWindowEstimate();
      if (i < _perWindowDrafts.length) {
        final d = _perWindowDrafts[i];
        final tid = _windowTypeIdForIndex(d.windowTypeIndex);
        if (tid != null && tid.isNotEmpty) {
          m['window_type_id'] = tid;
        }
        m['window_panel_count'] = d.panelCount;
        m['has_mesh'] = d.hasMesh == true;
      }
      list.add(m);
    }
    return list;
  }

  Future<void> _saveFlowDraft() async {
    if (_boardEstimateMode || !_didInit || _isSavingRouteDraft) return;
    _isSavingRouteDraft = true;
    try {
      await HomeownerEstimateFeatureAccess.saveDraft(
        draftId: EstimateDraftFlowTypes.windows,
        flowType: EstimateDraftFlowTypes.windows,
        draftKey: EstimateDraftKeys.latest,
        payload: <String, dynamic>{
          'materialType': _materialType,
          'windowCount': _windowNames.length,
          'selectedWindowIndex': _selectedWindowIndex,
          'windowEstimates': _windowEstimatesMergedWithTypeStep(),
          if (_estimateNameFromFlow.isNotEmpty)
            'estimateName': _estimateNameFromFlow,
          'folderIconId': _folderIconFromFlowId,
          if (_boardEstimateMode) 'boardEstimateMode': true,
          if (_boardEstimateId != null) 'boardEstimateId': _boardEstimateId,
        },
      );
    } finally {
      _isSavingRouteDraft = false;
    }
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
          if (_d.windowTypeIndex != null && _d.windowTypeIndex != 2) ...[
            SizedBox(height: data.sy(16)),
            Row(
              children: [
                Expanded(child: _heading(data, 'Select Mesh')),
                _YesNoToggle(
                  data: data,
                  value: _d.hasMesh,
                  enabled: _d.windowTypeIndex != 0,
                  onChanged: (v) => setState(() {
                    _d.hasMesh = v;
                    _saveFlowDraft();
                  }),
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
                enabled: _d.panelCount > 0,
                onTap: () => setState(() {
                  _d.panelCount = (_d.panelCount - 1).clamp(0, 99);
                  _applyMeshAutoWhenTwoPanels();
                  _saveFlowDraft();
                }),
              ),
              SizedBox(width: data.sx(16)),
              SizedBox(
                width: data.sx(64).clamp(56.0, 64.0),
                child: Text(
                  _d.panelCount < 1 ? '—' : '${_d.panelCount}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkText
                        : const Color(0xFF0A0A0A),
                    fontSize: data.sp(30).clamp(24.0, 30.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(width: data.sx(16)),
              _StepButton(
                data: data,
                label: '+',
                enabled: true,
                onTap: () => setState(() {
                  _d.panelCount = (_d.panelCount + 1).clamp(0, 99);
                  _applyMeshAutoWhenTwoPanels();
                  _saveFlowDraft();
                }),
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
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkSurface
              : Colors.white,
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
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF101828),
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
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkMutedText
                    : const Color(0xFF4A5565),
                fontSize: data.sp(12).clamp(11.0, 12.0),
                fontWeight: FontWeight.w400,
                height: 20 / 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(ResponsivePageData data) {
    return HomeOwnerProgressChromeFooter(
      data: data,
      child: Row(
        children: [
          HomeOwnerWizardProgressStepper(data: data, currentStep: 2),
          const Spacer(),
          HomeOwnerWizardNextButton(
            data: data,
            enabled: _canProceedToGallery,
            onPressed: () => AppRouter.push(
              context,
              AppRouter.homeOwnerInspirationGallery,
              arguments: {
                'windowEstimates': _windowEstimatesMergedWithTypeStep(),
                'materialType': _materialType,
                'flowKind': 'windowEstimate',
                'selectedWindowIndex': _selectedWindowIndex,
                'windowTypeId': _windowTypeIdForIndex(_d.windowTypeIndex) ?? '',
                'windowPanelCount': _d.panelCount,
                if (_estimateNameFromFlow.isNotEmpty)
                  'estimateName': _estimateNameFromFlow,
                'folderIconId': _folderIconFromFlowId,
                if (_boardEstimateMode) 'boardEstimateMode': true,
                if (_boardEstimateId != null)
                  'boardEstimateId': _boardEstimateId,
              },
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
    final selected = _d.windowTypeIndex == index;
    return InkWell(
      onTap: () => setState(() {
        _d.windowTypeIndex = index;
        if (index == 2) {
          _d.hasMesh = false;
          _d.panelCount = 1;
        } else if (index == 0) {
          _applySlidingWindowDefaults(_d);
        } else if (index == 1) {
          // Open hinged: 2 panels + mesh Yes by default.
          _d.panelCount = 2;
          _d.hasMesh = true;
        } else {
          _d.hasMesh = null;
        }
        _saveFlowDraft();
      }),
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        height: data.sy(85).clamp(80.0, 88.0),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkSurface
              : (selected ? const Color(0xFFF0F5F3) : Colors.white),
          borderRadius: BorderRadius.circular(data.sr(8)),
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
                width: data.sr(30),
                height: data.sr(24),
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
                placeholderBuilder: (_) =>
                    SizedBox(width: data.sr(30), height: data.sr(24)),
              )
            else
              Icon(
                icon,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF4A5565),
                size: data.sr(30),
              ),
            SizedBox(height: data.sy(4)),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF646464),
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
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkText
            : const Color(0xFF4A5565),
        fontSize: data.sp(16).clamp(14.0, 16.0),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _subHeading(ResponsivePageData data, String text) {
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
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.data, required this.child});

  final ResponsivePageData data;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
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
      child: child,
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.data,
    required this.label,
    required this.onTap,
    this.enabled = true,
  });

  final ResponsivePageData data;
  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: enabled ? onTap : null,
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
            color: enabled ? const Color(0x1A000000) : const Color(0x0D000000),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: enabled
                  ? (isDark ? AppColors.darkText : const Color(0xFF0A0A0A))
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

class _YesNoToggle extends StatelessWidget {
  const _YesNoToggle({
    required this.data,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final ResponsivePageData data;
  final bool? value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final width = data.sx(50).clamp(46.0, 52.0);
    final height = data.sy(24).clamp(22.0, 25.0);
    final thumbSize = height - 4;
    final settled = value != null;
    final yesSelected = value == true;
    return InkWell(
      onTap: () {
        if (!enabled) return;
        final v = value;
        if (v == null) {
          onChanged(true);
        } else {
          onChanged(!v);
        }
      },
      borderRadius: BorderRadius.circular(height / 2),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: width,
        height: height,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          gradient: settled ? AppColors.primaryGrGradient : null,
          color: settled ? null : const Color(0xFFE5E7EB),
          backgroundBlendMode: enabled ? null : BlendMode.saturation,
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: Stack(
          children: [
            Align(
              alignment: settled
                  ? (yesSelected ? Alignment.centerLeft : Alignment.centerRight)
                  : Alignment.center,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: data.sx(6)),
                child: Text(
                  settled ? (yesSelected ? 'Yes' : 'No') : '—',
                  style: TextStyle(
                    color: settled
                        ? const Color(0xFFE5E7EB)
                        : const Color(0xFF6B7280),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: settled
                  ? (yesSelected ? Alignment.centerRight : Alignment.centerLeft)
                  : Alignment.center,
              child: Container(
                width: thumbSize,
                height: thumbSize,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: settled
                      ? null
                      : const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 2,
                            offset: Offset(0, 1),
                          ),
                        ],
                ),
              ),
            ),
          ],
        ),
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

import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/build_boards/domain/entities/build_board.dart';
import 'package:app/features/build_boards/domain/build_board_category_contract.dart';
import 'package:app/features/build_boards/presentation/widgets/build_board_action_ui.dart';
import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/features/estimates/shared/data/services/window_estimate_material_pricing.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:app/features/estimates/shared/presentation/support/saved_estimate_navigation.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum HomeownerBuildCategoryMode { build, renovation }

class HomeownerBuildCategoriesPage extends StatefulWidget {
  const HomeownerBuildCategoriesPage({
    super.key,
    required this.mode,
    this.parentBoardTitle,
    this.initialFolders = const [],
    this.onFoldersChanged,
  });

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final HomeownerBuildCategoryMode mode;
  final String? parentBoardTitle;
  final List<BuildBoardFolder> initialFolders;
  final ValueChanged<List<BuildBoardFolder>>? onFoldersChanged;

  static const _allCategories = <_BuildCategoryItem>[
    _BuildCategoryItem(
      label: 'Architecture',
      description: 'Plans, layouts and structural design',
      imageAsset: 'assets/images/build_category_architecture_earthy_3d.png',
      icon: Icons.architecture_rounded,
      color: Color(0xFF4F9672),
    ),
    _BuildCategoryItem(
      label: 'Main Gate',
      description: 'Exterior gates and entry solutions',
      imageAsset: 'assets/images/build_category_main_gate_earthy_3d.png',
      icon: Icons.fence_rounded,
      color: Color(0xFFE56A3A),
    ),
    _BuildCategoryItem(
      label: 'Entrance Door',
      description: 'Main entrance doors and finishes',
      imageAsset: 'assets/images/build_category_entrance_door_earthy_3d.png',
      icon: Icons.door_front_door_rounded,
      color: Color(0xFF7E57C2),
    ),
    _BuildCategoryItem(
      label: 'Room Door',
      description: 'Interior doors for every room',
      imageAsset: 'assets/images/build_category_room_door_earthy_3d.png',
      icon: Icons.meeting_room_rounded,
      color: Color(0xFF3978C5),
    ),
    _BuildCategoryItem(
      label: 'Window',
      description: 'Window styles, frames and glazing',
      imageAsset: 'assets/images/build_category_window_earthy_3d.png',
      icon: Icons.window_rounded,
      color: Color(0xFF1595A5),
    ),
    _BuildCategoryItem(
      label: 'Railing',
      description: 'Balcony, stair and terrace railings',
      imageAsset: 'assets/images/build_category_railing_earthy_3d.png',
      icon: Icons.stairs_rounded,
      color: Color(0xFFD99A19),
    ),
    _BuildCategoryItem(
      label: 'Safety Grills',
      description: 'Secure and decorative grill work',
      imageAsset: 'assets/images/build_category_safety_grills_earthy_3d.png',
      icon: Icons.grid_on_rounded,
      color: Color(0xFFD65353),
    ),
    _BuildCategoryItem(
      label: 'Kitchen Cabinets',
      description: 'Cabinet layouts, finishes and storage ideas',
      imageAsset: 'assets/images/build_category_kitchen_cabinets_earthy_3d.png',
      icon: Icons.kitchen_rounded,
      color: Color(0xFFB06D34),
    ),
    _BuildCategoryItem(
      label: 'Clothing Wardrobe',
      description: 'Wardrobe layouts and organization ideas',
      imageAsset:
          'assets/images/build_category_clothing_wardrobe_earthy_3d.png',
      icon: Icons.checkroom_rounded,
      color: Color(0xFF8B5E3C),
    ),
    _BuildCategoryItem(
      label: 'Wardrobe Panels',
      description: 'Panel styles, colors and finishes',
      imageAsset: 'assets/images/build_category_wardrobe_panels_earthy_3d.png',
      icon: Icons.view_column_rounded,
      color: Color(0xFF6B7280),
    ),
    _BuildCategoryItem(
      label: 'Space Designer',
      description: 'Room interiors and redesign inspiration',
      imageAsset: 'assets/images/build_category_space_designer_earthy_3d.png',
      icon: Icons.chair_alt_rounded,
      color: Color(0xFF9A6EB2),
    ),
    _BuildCategoryItem(
      label: 'Ceilings',
      description: 'Ceiling design and installation',
      imageAsset: 'assets/images/build_category_ceilings_earthy_3d.png',
      icon: Icons.roofing_rounded,
      color: Color(0xFF4E9A55),
    ),
    _BuildCategoryItem(
      label: 'Estimation',
      description: 'Plan and organize project estimates',
      imageAsset: 'assets/images/build_category_estimation_earthy_3d.png',
      icon: Icons.calculate_rounded,
      color: Color(0xFF9A4EAD),
    ),
  ];

  @override
  State<HomeownerBuildCategoriesPage> createState() =>
      _HomeownerBuildCategoriesPageState();
}

class _HomeownerBuildCategoriesPageState
    extends State<HomeownerBuildCategoriesPage> {
  static final _pkrFormat = NumberFormat('#,##0', 'en_PK');

  late List<BuildBoardFolder> _folders;
  final _estimationCardKey = GlobalKey();
  bool _estimationExpanded = false;

  String get _parentTitle {
    final title = widget.parentBoardTitle?.trim();
    if (title != null && title.isNotEmpty) return title;
    return widget.mode == HomeownerBuildCategoryMode.build
        ? 'Build from Scratch'
        : 'Renovation & Designs';
  }

  List<_BuildCategoryItem> get _availableCategories {
    final allowed = widget.mode == HomeownerBuildCategoryMode.renovation
        ? BuildBoardCategoryContract.renovationCategories
        : BuildBoardCategoryContract.buildCategories;
    return HomeownerBuildCategoriesPage._allCategories
        .where((category) => allowed.contains(category.label))
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    final initialFolders = List<BuildBoardFolder>.from(widget.initialFolders);
    for (final category in _availableCategories) {
      if (initialFolders.any(
        (folder) => folder.categoryKey == category.label,
      )) {
        continue;
      }
      initialFolders.add(
        BuildBoardFolder(
          id: 'default-${_slug(category.label)}',
          title: category.label,
          categoryKey: category.label,
        ),
      );
    }
    final availableCategoryKeys = _availableCategories
        .map((category) => category.label)
        .toSet();
    final knownCategoryKeys = HomeownerBuildCategoriesPage._allCategories
        .map((category) => category.label)
        .toSet();
    _folders = [
      for (final category in HomeownerBuildCategoriesPage._allCategories)
        ...initialFolders.where(
          (folder) =>
              availableCategoryKeys.contains(folder.categoryKey) &&
              folder.categoryKey == category.label,
        ),
      ...initialFolders.where(
        (folder) => !knownCategoryKeys.contains(folder.categoryKey),
      ),
    ];
  }

  String _slug(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  _BuildCategoryItem _definitionFor(BuildBoardFolder folder) {
    return HomeownerBuildCategoriesPage._allCategories.firstWhere(
      (category) => category.label == folder.categoryKey,
      orElse: () => HomeownerBuildCategoriesPage._allCategories.first,
    );
  }

  void _notifyFoldersChanged() {
    widget.onFoldersChanged?.call(
      List<BuildBoardFolder>.unmodifiable(_folders),
    );
  }

  Future<void> _renameFolder(int index) async {
    final updatedName = await showBuildBoardNameDialog(
      context: context,
      title: 'Edit folder name',
      fieldLabel: 'Folder name',
      initialValue: _folders[index].title,
    );
    if (updatedName == null || !mounted) return;
    setState(() {
      _folders[index] = _folders[index].copyWith(title: updatedName);
    });
    _notifyFoldersChanged();
  }

  void _duplicateFolder(int index) {
    final source = _folders[index];
    setState(() {
      _folders.insert(
        index + 1,
        source.copyWith(
          id: '${source.id}-${DateTime.now().microsecondsSinceEpoch}',
          title: 'Copy of ${source.title}',
          savedEstimateDesignIds: const [],
          savedDesigns: const [],
        ),
      );
    });
    _notifyFoldersChanged();
  }

  void _goBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    AppRouter.go(context, AppRouter.homeOwnerBuildBoards);
  }

  void _openFolder(
    BuildContext context,
    BuildBoardFolder folder,
    _BuildCategoryItem category,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(
          name: AppRouter.homeOwnerBuildCategoryFolder,
        ),
        builder: (_) => _BuildCategoryFolderPage(
          mode: widget.mode,
          parentTitle: _parentTitle,
          folderTitle: folder.title,
          category: category,
          linkedEstimateDesignIds: folder.savedEstimateDesignIds,
          savedDesigns: folder.savedDesigns,
          onLinkedEstimateIdsChanged: (designIds) {
            final folderIndex = _folders.indexWhere(
              (candidate) => candidate.id == folder.id,
            );
            if (folderIndex == -1) return;
            setState(() {
              _folders[folderIndex] = _folders[folderIndex].copyWith(
                savedEstimateDesignIds: designIds,
              );
            });
            _notifyFoldersChanged();
          },
          onSavedDesignsChanged: (designs) {
            final folderIndex = _folders.indexWhere(
              (candidate) => candidate.id == folder.id,
            );
            if (folderIndex == -1) return;
            setState(() {
              _folders[folderIndex] = _folders[folderIndex].copyWith(
                savedDesigns: designs,
              );
            });
            _notifyFoldersChanged();
          },
        ),
      ),
    );
  }

  double? _numberValue(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is! String) return null;
    return double.tryParse(value.replaceAll(',', '').trim());
  }

  double? _estimateTotal(SavedEstimate estimate, MaterialPricingDoc pricing) {
    final payload = estimate.detailPayload;
    for (final key in const [
      'total',
      'totalPrice',
      'estimatedTotal',
      'grandTotal',
      'totalPkr',
    ]) {
      final value = _numberValue(payload[key]);
      if (value != null && value >= 0) return value;
    }

    final rawWindows = payload['windowEstimates'];
    if (rawWindows is! List) return null;
    final windows = rawWindows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
    if (windows.isEmpty) return null;
    final materialType = (payload['materialType'] ?? 'Aluminum').toString();
    final brandKey = WindowEstimateMaterialPricing.selectedBrandKeyForWindows(
      materialType,
      windows,
    );
    if (brandKey != null) {
      return WindowEstimateMaterialPricing.totalPkrAcrossWindowsForBrandKey(
        doc: pricing,
        materialType: materialType,
        windowEstimates: windows,
        brandKey: brandKey,
      );
    }
    final comparison =
        WindowEstimateMaterialPricing.allBrandTotalsAcrossWindows(
          doc: pricing,
          materialType: materialType,
          windowEstimates: windows,
        );
    return comparison.isEmpty ? null : comparison.first.total;
  }

  List<_BuildBudgetFolderSummary> _budgetSummaries(
    List<SavedEstimate> estimates,
    MaterialPricingDoc pricing,
  ) {
    final estimatesById = {
      for (final estimate in estimates) estimate.designId: estimate,
    };
    final countedIds = <String>{};
    final summaries = <_BuildBudgetFolderSummary>[];
    for (final folder in _folders) {
      if (folder.categoryKey == 'Estimation') continue;
      final lines = <_BuildBudgetEstimateLine>[];
      for (final designId in folder.savedEstimateDesignIds) {
        if (!countedIds.add(designId)) continue;
        final estimate = estimatesById[designId];
        if (estimate == null) continue;
        lines.add(
          _BuildBudgetEstimateLine(
            title: estimate.title,
            amount: _estimateTotal(estimate, pricing),
          ),
        );
      }
      if (lines.isNotEmpty) {
        summaries.add(
          _BuildBudgetFolderSummary(folderTitle: folder.title, lines: lines),
        );
      }
    }
    return summaries;
  }

  void _toggleEstimation() {
    final shouldExpand = !_estimationExpanded;
    setState(() => _estimationExpanded = shouldExpand);
    if (!shouldExpand) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cardContext = _estimationCardKey.currentContext;
      if (!mounted || cardContext == null) return;
      Scrollable.ensureVisible(
        cardContext,
        alignment: 0.18,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final routeBackdrop = HomeOwnerMintSheetColors.mintBackgroundOf(context);

    return ResponsivePage(
      designWidth: HomeownerBuildCategoriesPage._designWidth,
      designHeight: HomeownerBuildCategoriesPage._designHeight,
      backgroundColor: routeBackdrop,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        return HomeOwnerStackedRouteWithBottomChrome(
          data: data,
          backdrop: routeBackdrop,
          main: HomeOwnerMintSheetBody(
            data: data,
            sheetBottomPadding: 20,
            header: HomeOwnerMintMessagesHeaderRow(
              data: data,
              title: _parentTitle,
              onBack: () => _goBack(context),
            ),
            sheetChild: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    data.sx(4),
                    data.sy(2),
                    data.sx(4),
                    data.sy(16),
                  ),
                  child: Text(
                    'Plan following',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : AppColors.mutedText,
                      fontSize: data.sp(13.5).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<SavedEstimate>>(
                    stream:
                        HomeownerEstimateFeatureAccess.watchCurrentScopeEstimates(),
                    builder: (context, estimateSnapshot) {
                      return StreamBuilder<MaterialPricingDoc>(
                        stream: MaterialPricingService.watch(),
                        builder: (context, pricingSnapshot) {
                          final summaries = _budgetSummaries(
                            estimateSnapshot.data ?? const [],
                            pricingSnapshot.data ??
                                MaterialPricingDoc.defaults(),
                          );
                          return ListView.builder(
                            padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
                              context,
                              data,
                            ),
                            itemCount: _folders.length,
                            itemBuilder: (context, index) {
                              final folder = _folders[index];
                              final category = _definitionFor(folder);
                              return Padding(
                                padding: EdgeInsets.only(bottom: data.sy(10)),
                                child: category.label == 'Estimation'
                                    ? KeyedSubtree(
                                        key: _estimationCardKey,
                                        child: _BuildBudgetSummaryCard(
                                          data: data,
                                          item: category,
                                          summaries: summaries,
                                          expanded: _estimationExpanded,
                                          formatPkr: (amount) =>
                                              'PKR ${_pkrFormat.format(amount)}',
                                          onTap: _toggleEstimation,
                                        ),
                                      )
                                    : _BuildCategoryFolderCard(
                                        data: data,
                                        folder: folder,
                                        item: category,
                                        onRename: () => _renameFolder(index),
                                        onDuplicate: () =>
                                            _duplicateFolder(index),
                                        onTap: () => _openFolder(
                                          context,
                                          folder,
                                          category,
                                        ),
                                      ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          bottom: HomeOwnerBottomNav(
            data: data,
            activeTab: HomeOwnerNavTab.home,
            disableActiveState: true,
            useViewPaddingBottomInset: true,
            onTabSelected: (index) =>
                HomeOwnerBottomNav.navigateToDashboardTab(context, index),
          ),
        );
      },
    );
  }
}

class _BuildCategoryFolderPage extends StatefulWidget {
  const _BuildCategoryFolderPage({
    required this.mode,
    required this.parentTitle,
    required this.folderTitle,
    required this.category,
    required this.linkedEstimateDesignIds,
    required this.savedDesigns,
    required this.onLinkedEstimateIdsChanged,
    required this.onSavedDesignsChanged,
  });

  final HomeownerBuildCategoryMode mode;
  final String parentTitle;
  final String folderTitle;
  final _BuildCategoryItem category;
  final List<String> linkedEstimateDesignIds;
  final List<BuildBoardSavedDesign> savedDesigns;
  final ValueChanged<List<String>> onLinkedEstimateIdsChanged;
  final ValueChanged<List<BuildBoardSavedDesign>> onSavedDesignsChanged;

  @override
  State<_BuildCategoryFolderPage> createState() =>
      _BuildCategoryFolderPageState();
}

class _BuildCategoryFolderPageState extends State<_BuildCategoryFolderPage> {
  late Set<String> _linkedEstimateDesignIds;
  late List<BuildBoardSavedDesign> _savedDesigns;

  _BuildCategoryItem get category => widget.category;
  String get parentTitle => widget.parentTitle;
  String get folderTitle => widget.folderTitle;

  @override
  void initState() {
    super.initState();
    _linkedEstimateDesignIds = widget.linkedEstimateDesignIds.toSet();
    _savedDesigns = List<BuildBoardSavedDesign>.from(widget.savedDesigns);
  }

  bool get _isRenovation =>
      widget.mode == HomeownerBuildCategoryMode.renovation;

  bool get _supportsEstimateCreation =>
      !_isRenovation &&
      BuildBoardCategoryContract.supportsEstimateCreation(category.label);

  bool _matchesCategory(SavedEstimate estimate) {
    final searchable =
        [
              estimate.flowLabel,
              estimate.detailPayload['type'],
              estimate.detailPayload['flowKind'],
            ]
            .whereType<Object>()
            .map((value) => value.toString().toLowerCase())
            .join(' ');
    return switch (category.label) {
      'Architecture' => searchable.contains('architecture'),
      'Main Gate' =>
        searchable.contains('main gate') ||
            searchable.contains('maingate') ||
            searchable.contains('main-gate'),
      'Entrance Door' =>
        searchable.contains('entrance door') ||
            searchable.contains('entrancedoor'),
      'Room Door' =>
        searchable.contains('room door') || searchable.contains('roomdoor'),
      'Window' => searchable.contains('window'),
      'Railing' => searchable.contains('railing'),
      'Safety Grills' =>
        searchable.contains('safety') || searchable.contains('grill'),
      'Ceilings' => searchable.contains('ceiling'),
      _ => false,
    };
  }

  Map<String, dynamic> _estimateDocument(SavedEstimate estimate) => {
    ...estimate.detailPayload,
    'designId': estimate.designId,
    'title': estimate.title,
    if (estimate.folderIconId != null) 'folderIconId': estimate.folderIconId,
    if (estimate.flowLabel != null) 'type': estimate.flowLabel,
  };

  Future<void> _openSavedEstimate(
    BuildContext context,
    SavedEstimate estimate,
  ) async {
    final document = _estimateDocument(estimate);
    await AppRouter.push<void>(
      context,
      savedEstimateDetailRoute(document),
      arguments: savedEstimateOpenArguments(
        document,
        firestoreDocId: estimate.remoteId,
      ),
    );
    await _pruneMissingLinkedEstimates();
  }

  Future<void> _pruneMissingLinkedEstimates() async {
    final estimates =
        await HomeownerEstimateFeatureAccess.watchCurrentScopeEstimates().first;
    final existingIds = estimates.map((estimate) => estimate.designId).toSet();
    final updatedIds = _linkedEstimateDesignIds.intersection(existingIds);
    if (!mounted || updatedIds.length == _linkedEstimateDesignIds.length) {
      return;
    }
    setState(() => _linkedEstimateDesignIds = updatedIds);
    widget.onLinkedEstimateIdsChanged(updatedIds.toList(growable: false));
  }

  Future<void> _createEstimate(BuildContext context) async {
    final boardEstimateId =
        'board-estimate-${DateTime.now().microsecondsSinceEpoch}';
    final estimatesBefore =
        await HomeownerEstimateFeatureAccess.watchCurrentScopeEstimates().first;
    final matchingBefore = <String, DateTime>{
      for (final estimate in estimatesBefore.where(_matchesCategory))
        estimate.designId: estimate.updatedAt,
    };
    if (!context.mounted) return;
    final navigation = switch (category.label) {
      'Architecture' => AppRouter.push<void>(
        context,
        AppRouter.homeOwnerExteriorPlotSizes,
        arguments: {
          'boardEstimateMode': true,
          'boardEstimateId': boardEstimateId,
        },
      ),
      'Main Gate' => _openGallery(
        context,
        flowKind: 'mainGate',
        flowLabel: 'Main Gate',
        boardEstimateId: boardEstimateId,
      ),
      'Entrance Door' => _openGallery(
        context,
        flowKind: 'entranceDoor',
        flowLabel: 'Entrance Door',
        boardEstimateId: boardEstimateId,
      ),
      'Room Door' => _openGallery(
        context,
        flowKind: 'roomDoor',
        flowLabel: 'Room Door',
        boardEstimateId: boardEstimateId,
      ),
      'Window' => _openGallery(
        context,
        flowKind: 'windowEstimate',
        flowLabel: 'Windows',
        boardEstimateId: boardEstimateId,
        extraArguments: const {'galleryFirstToMeasurements': true},
      ),
      'Railing' => _openGallery(
        context,
        flowKind: 'safetyGrills',
        flowLabel: 'Railings',
        boardEstimateId: boardEstimateId,
        extraArguments: const {'railingsGrillsLine': 'railings'},
      ),
      'Safety Grills' => _openGallery(
        context,
        flowKind: 'safetyGrills',
        flowLabel: 'Safety Grills',
        boardEstimateId: boardEstimateId,
        extraArguments: const {'railingsGrillsLine': 'safety_grills'},
      ),
      'Ceilings' => AppRouter.push<void>(
        context,
        AppRouter.homeOwnerCeilings,
        arguments: {
          'boardEstimateMode': true,
          'boardEstimateId': boardEstimateId,
        },
      ),
      _ => null,
    };
    if (navigation == null) return;
    await navigation;
    final estimatesAfter =
        await HomeownerEstimateFeatureAccess.watchCurrentScopeEstimates().first;
    final newDesignIds = estimatesAfter
        .where(_matchesCategory)
        .where((item) {
          final previousUpdatedAt = matchingBefore[item.designId];
          return previousUpdatedAt == null ||
              item.updatedAt.isAfter(previousUpdatedAt);
        })
        .map((item) => item.designId);
    final updatedIds = {..._linkedEstimateDesignIds, ...newDesignIds};
    if (!mounted || updatedIds.length == _linkedEstimateDesignIds.length) {
      return;
    }
    setState(() => _linkedEstimateDesignIds = updatedIds);
    widget.onLinkedEstimateIdsChanged(updatedIds.toList(growable: false));
  }

  Future<void> _openGallery(
    BuildContext context, {
    required String flowKind,
    required String flowLabel,
    required String boardEstimateId,
    Map<String, dynamic> extraArguments = const {},
  }) {
    return AppRouter.push<void>(
      context,
      AppRouter.homeOwnerInspirationGallery,
      arguments: <String, dynamic>{
        'flowKind': flowKind,
        'flowLabel': flowLabel,
        'boardEstimateMode': true,
        'boardEstimateId': boardEstimateId,
        if (category.label == 'Window') 'materialType': 'Aluminum',
        ...extraArguments,
      },
    );
  }

  Map<String, dynamic> _renovationGalleryArguments() {
    final route = switch (category.label) {
      'Architecture' => ('architecture', 'exteriorPlotAll', 'Architecture'),
      'Main Gate' => ('main_gate', 'mainGate', 'Main Gate'),
      'Entrance Door' => ('entrance_door', 'entranceDoor', 'Entrance Door'),
      'Room Door' => ('room_door', 'roomDoor', 'Room Door'),
      'Window' => ('windows', 'windowEstimate', 'Windows'),
      'Railing' => ('railings', 'safetyGrills', 'Railings'),
      'Safety Grills' => ('safety_grills', 'safetyGrills', 'Safety Grills'),
      'Kitchen Cabinets' => (
        'kitchen_wardrobe',
        'kitchenWardrobe',
        'Kitchen Cabinets',
      ),
      'Clothing Wardrobe' => (
        'clothing_wardrobe',
        'clothingWardrobe',
        'Clothing Wardrobe',
      ),
      'Wardrobe Panels' => (
        'aluminum_panel',
        'aluminumPanel',
        'Wardrobe Panels',
      ),
      'Space Designer' => ('space_designer', 'spaceDesigner', 'Space Designer'),
      'Ceilings' => ('ceilings', 'ceilings', 'Ceilings'),
      _ => ('', '', category.label),
    };
    return <String, dynamic>{
      'categoryId': route.$1,
      'flowKind': route.$2,
      'flowLabel': route.$3,
      if (category.label == 'Railing') 'railingsGrillsLine': 'railings',
      if (category.label == 'Safety Grills')
        'railingsGrillsLine': 'safety_grills',
      'boardDesignMode': true,
      'boardSavedDesignIds': _savedDesigns
          .map((design) => design.designId)
          .toList(growable: false),
      'onBoardDesignToggle': _toggleBoardDesign,
    };
  }

  void _toggleBoardDesign(Map<String, dynamic> payload) {
    final design = BuildBoardSavedDesign.fromJson(payload);
    if (design.designId.isEmpty || !mounted) return;
    final existingIndex = _savedDesigns.indexWhere(
      (item) => item.designId == design.designId,
    );
    setState(() {
      if (existingIndex == -1) {
        _savedDesigns.add(design);
      } else {
        _savedDesigns.removeAt(existingIndex);
      }
    });
    widget.onSavedDesignsChanged(
      List<BuildBoardSavedDesign>.unmodifiable(_savedDesigns),
    );
  }

  Future<void> _browseDesigns(BuildContext context) async {
    await AppRouter.push<void>(
      context,
      AppRouter.homeOwnerInspirationGallery,
      arguments: _renovationGalleryArguments(),
    );
  }

  Future<void> _openSavedDesign(
    BuildContext context,
    BuildBoardSavedDesign design,
  ) async {
    await AppRouter.push<void>(
      context,
      AppRouter.homeOwnerInspirationProductDetails,
      arguments: <String, dynamic>{
        ...design.routeArguments,
        'designId': design.designId,
        'title': design.title,
        'previewImageUrl': design.previewImageUrl,
        if (design.productId != null) 'productId': design.productId,
        'boardDesignMode': true,
        'boardDesignInitiallySaved': true,
        'onBoardDesignToggle': _toggleBoardDesign,
      },
    );
  }

  Widget _buildSavedDesigns(ResponsivePageData data) {
    if (_savedDesigns.isEmpty) {
      return _BuildCategoryEstimateEmptyState(
        data: data,
        category: category,
        canCreate: false,
        emptyTitle: 'No designs saved here yet',
        emptyMessage:
            'Browse this category and save inspiration directly to this folder.',
      );
    }
    return ListView.separated(
      padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
        context,
        data,
      ).add(EdgeInsets.only(top: data.sy(2))),
      itemCount: _savedDesigns.length,
      separatorBuilder: (_, _) => SizedBox(height: data.sy(10)),
      itemBuilder: (context, index) {
        final design = _savedDesigns[index];
        return _BuildBoardSavedDesignCard(
          data: data,
          design: design,
          category: category,
          onTap: () => _openSavedDesign(context, design),
          onRemove: () => _toggleBoardDesign(design.toJson()),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final routeBackdrop = HomeOwnerMintSheetColors.mintBackgroundOf(context);

    return ResponsivePage(
      designWidth: HomeownerBuildCategoriesPage._designWidth,
      designHeight: HomeownerBuildCategoriesPage._designHeight,
      backgroundColor: routeBackdrop,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        return HomeOwnerStackedRouteWithBottomChrome(
          data: data,
          backdrop: routeBackdrop,
          main: HomeOwnerMintSheetBody(
            data: data,
            sheetBottomPadding: 20,
            header: HomeOwnerMintMessagesHeaderRow(
              data: data,
              title: folderTitle,
              onBack: () => Navigator.of(context).pop(),
            ),
            sheetChild: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    data.sx(4),
                    data.sy(2),
                    data.sx(4),
                    data.sy(16),
                  ),
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          parentTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.primaryGrEnd,
                            fontSize: data.sp(12),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: data.sx(6)),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: data.sr(16),
                          color: isDark
                              ? AppColors.darkMutedText
                              : AppColors.mutedText,
                        ),
                      ),
                      Text(
                        folderTitle,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkMutedText
                              : AppColors.mutedText,
                          fontSize: data.sp(12),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isRenovation
                      ? _buildSavedDesigns(data)
                      : StreamBuilder<List<SavedEstimate>>(
                          stream:
                              HomeownerEstimateFeatureAccess.watchCurrentScopeEstimates(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData &&
                                snapshot.connectionState ==
                                    ConnectionState.waiting) {
                              return Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primaryGrStart,
                                ),
                              );
                            }
                            final estimates = (snapshot.data ?? const [])
                                .where(_matchesCategory)
                                .where(
                                  (estimate) => _linkedEstimateDesignIds
                                      .contains(estimate.designId),
                                )
                                .toList(growable: false);
                            if (estimates.isEmpty) {
                              return _BuildCategoryEstimateEmptyState(
                                data: data,
                                category: category,
                                canCreate: _supportsEstimateCreation,
                              );
                            }
                            return ListView.separated(
                              padding:
                                  HomeOwnerStackedNavLayout.scrollBottomOnly(
                                    context,
                                    data,
                                  ).add(EdgeInsets.only(top: data.sy(2))),
                              itemCount: estimates.length,
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: data.sy(10)),
                              itemBuilder: (context, index) =>
                                  _BuildBoardSavedEstimateCard(
                                    data: data,
                                    estimate: estimates[index],
                                    category: category,
                                    onTap: () => _openSavedEstimate(
                                      context,
                                      estimates[index],
                                    ),
                                  ),
                            );
                          },
                        ),
                ),
                if (_isRenovation || _supportsEstimateCreation)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      0,
                      data.sy(10),
                      0,
                      HomeOwnerStackedNavLayout.scrollBottomOnly(
                        context,
                        data,
                      ).bottom,
                    ),
                    child: FilledButton.icon(
                      onPressed: () => _isRenovation
                          ? _browseDesigns(context)
                          : _createEstimate(context),
                      style: FilledButton.styleFrom(
                        minimumSize: Size.fromHeight(data.sy(48)),
                        backgroundColor: AppColors.primaryGrStart,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                      ),
                      icon: Icon(
                        _isRenovation
                            ? Icons.photo_library_outlined
                            : Icons.add_rounded,
                      ),
                      label: Text(
                        _isRenovation ? 'Browse designs' : 'Create estimate',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          bottom: HomeOwnerBottomNav(
            data: data,
            activeTab: HomeOwnerNavTab.home,
            disableActiveState: true,
            useViewPaddingBottomInset: true,
            onTabSelected: (index) =>
                HomeOwnerBottomNav.navigateToDashboardTab(context, index),
          ),
        );
      },
    );
  }
}

class _BuildCategoryEstimateEmptyState extends StatelessWidget {
  const _BuildCategoryEstimateEmptyState({
    required this.data,
    required this.category,
    required this.canCreate,
    this.emptyTitle,
    this.emptyMessage,
  });

  final ResponsivePageData data;
  final _BuildCategoryItem category;
  final bool canCreate;
  final String? emptyTitle;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: data.sx(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: data.sr(92),
              height: data.sr(92),
              padding: EdgeInsets.all(data.sr(12)),
              decoration: BoxDecoration(
                color: category.color.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Image.asset(
                category.imageAsset,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) => Icon(
                  category.icon,
                  color: category.color,
                  size: data.sr(38),
                ),
              ),
            ),
            SizedBox(height: data.sy(16)),
            Text(
              emptyTitle ??
                  (canCreate
                      ? 'No estimates saved here yet'
                      : 'No saved items yet'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? AppColors.darkText : AppColors.text,
                fontSize: data.sp(16),
                fontWeight: FontWeight.w700,
              ),
            ),
            if (canCreate || emptyMessage != null) ...[
              SizedBox(height: data.sy(6)),
              Text(
                emptyMessage ??
                    'Create an estimate and save it to keep it available in this folder.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? AppColors.darkMutedText : AppColors.mutedText,
                  fontSize: data.sp(11.5).clamp(10.5, 12.0),
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BuildBoardSavedDesignCard extends StatelessWidget {
  const _BuildBoardSavedDesignCard({
    required this.data,
    required this.design,
    required this.category,
    required this.onTap,
    required this.onRemove,
  });

  final ResponsivePageData data;
  final BuildBoardSavedDesign design;
  final _BuildCategoryItem category;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: HomeOwnerMintSheetColors.sheetCardOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(data.sr(8)),
        side: BorderSide(
          color: HomeOwnerMintSheetColors.innerCardBorderOf(context),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(data.sr(10)),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(data.sr(7)),
                child: SizedBox(
                  width: data.sr(64),
                  height: data.sr(64),
                  child: FirestoreImage(
                    uri: design.previewImageUrl,
                    fit: BoxFit.cover,
                    placeholder: Container(
                      color: category.color.withValues(alpha: 0.10),
                      padding: EdgeInsets.all(data.sr(8)),
                      child: Image.asset(category.imageAsset),
                    ),
                  ),
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      design.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? AppColors.darkText : AppColors.text,
                        fontSize: data.sp(13.5).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: data.sy(5)),
                    Text(
                      'Saved in this board',
                      style: TextStyle(
                        color: AppColors.primaryGrStart,
                        fontSize: data.sp(10.5).clamp(9.5, 11.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove from board',
                onPressed: onRemove,
                icon: const Icon(Icons.bookmark_remove_outlined),
                color: isDark ? AppColors.darkMutedText : AppColors.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BuildBoardSavedEstimateCard extends StatelessWidget {
  const _BuildBoardSavedEstimateCard({
    required this.data,
    required this.estimate,
    required this.category,
    required this.onTap,
  });

  final ResponsivePageData data;
  final SavedEstimate estimate;
  final _BuildCategoryItem category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: HomeOwnerMintSheetColors.sheetCardOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(data.sr(8)),
        side: BorderSide(
          color: HomeOwnerMintSheetColors.innerCardBorderOf(context),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(8)),
        child: Padding(
          padding: EdgeInsets.all(data.sr(12)),
          child: Row(
            children: [
              Container(
                width: data.sr(48),
                height: data.sr(48),
                padding: EdgeInsets.all(data.sr(6)),
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(data.sr(8)),
                ),
                child: Image.asset(
                  category.imageAsset,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, _, _) => Icon(
                    category.icon,
                    color: category.color,
                    size: data.sr(24),
                  ),
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      estimate.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? AppColors.darkText : AppColors.text,
                        fontSize: data.sp(13.5).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: data.sy(4)),
                    Text(
                      estimate.dateText,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkMutedText
                            : AppColors.mutedText,
                        fontSize: data.sp(10.5).clamp(9.5, 11.0),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark ? AppColors.darkMutedText : AppColors.mutedText,
                size: data.sr(22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BuildCategoryFolderCard extends StatelessWidget {
  const _BuildCategoryFolderCard({
    required this.data,
    required this.folder,
    required this.item,
    required this.onRename,
    required this.onDuplicate,
    required this.onTap,
  });

  final ResponsivePageData data;
  final BuildBoardFolder folder;
  final _BuildCategoryItem item;
  final VoidCallback onRename;
  final VoidCallback onDuplicate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark
          ? AppColors.darkSurface
          : HomeOwnerMintSheetColors.sheetCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(data.sr(8)),
        side: BorderSide(
          color: HomeOwnerMintSheetColors.innerCardBorderOf(context),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(8)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            data.sx(18),
            data.sy(14),
            data.sx(14),
            data.sy(14),
          ),
          child: Row(
            children: [
              SizedBox(
                width: data.sr(62).clamp(56.0, 64.0),
                height: data.sr(62).clamp(56.0, 64.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: data.sr(48),
                      height: data.sr(48),
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: 0.09),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Image.asset(
                      item.imageAsset,
                      width: data.sr(62).clamp(56.0, 64.0),
                      height: data.sr(62).clamp(56.0, 64.0),
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, _, _) =>
                          Icon(item.icon, color: item.color, size: data.sr(25)),
                    ),
                  ],
                ),
              ),
              SizedBox(width: data.sx(16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      folder.title,
                      style: TextStyle(
                        color: isDark ? AppColors.darkText : AppColors.text,
                        fontSize: data.sp(16).clamp(14.0, 16.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: data.sy(3)),
                    Text(
                      item.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkMutedText
                            : AppColors.mutedText,
                        fontSize: data.sp(11.5).clamp(10.5, 12.0),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_FolderAction>(
                tooltip: 'Folder options',
                color: HomeOwnerMintSheetColors.sheetCardOf(context),
                surfaceTintColor: Colors.transparent,
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(data.sr(8)),
                  side: BorderSide(
                    color: HomeOwnerMintSheetColors.innerCardBorderOf(context),
                  ),
                ),
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: isDark ? AppColors.darkMutedText : AppColors.mutedText,
                  size: data.sr(22),
                ),
                onSelected: (action) {
                  switch (action) {
                    case _FolderAction.rename:
                      onRename();
                    case _FolderAction.duplicate:
                      onDuplicate();
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: _FolderAction.rename,
                    child: BuildBoardPopupMenuRow(
                      icon: Icons.edit_outlined,
                      label: 'Edit name',
                    ),
                  ),
                  PopupMenuItem(
                    value: _FolderAction.duplicate,
                    child: BuildBoardPopupMenuRow(
                      icon: Icons.copy_rounded,
                      label: 'Duplicate folder',
                    ),
                  ),
                ],
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark ? AppColors.darkMutedText : AppColors.mutedText,
                size: data.sr(22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BuildBudgetSummaryCard extends StatelessWidget {
  const _BuildBudgetSummaryCard({
    required this.data,
    required this.item,
    required this.summaries,
    required this.expanded,
    required this.formatPkr,
    required this.onTap,
  });

  final ResponsivePageData data;
  final _BuildCategoryItem item;
  final List<_BuildBudgetFolderSummary> summaries;
  final bool expanded;
  final String Function(double amount) formatPkr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final estimateCount = summaries.fold<int>(
      0,
      (count, summary) => count + summary.lines.length,
    );
    final unavailableCount = summaries.fold<int>(
      0,
      (count, summary) => count + summary.unavailableCount,
    );
    final total = summaries.fold<double>(
      0,
      (sum, summary) => sum + summary.total,
    );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(data.sr(8)),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: AppColors.primaryGrGradient,
          borderRadius: BorderRadius.circular(data.sr(8)),
          boxShadow: AppColors.summaryPrimaryCardShadow,
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              data.sx(18),
              data.sy(14),
              data.sx(16),
              data.sy(14),
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: data.sr(58),
                        height: data.sr(58),
                        padding: EdgeInsets.all(data.sr(3)),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Image.asset(
                          item.imageAsset,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, _, _) => Icon(
                            item.icon,
                            color: Colors.white,
                            size: data.sr(29),
                          ),
                        ),
                      ),
                      SizedBox(width: data.sx(14)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Project budget',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: data.sp(11.5).clamp(10.5, 12.0),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: data.sy(2)),
                            Text(
                              formatPkr(total),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: data.sp(20).clamp(18.0, 21.0),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: data.sy(2)),
                            Text(
                              estimateCount == 0
                                  ? 'No estimates saved yet'
                                  : '$estimateCount ${estimateCount == 1 ? 'estimate' : 'estimates'} in ${summaries.length} ${summaries.length == 1 ? 'folder' : 'folders'}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: data.sp(10.5).clamp(9.5, 11.0),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: Colors.white,
                        size: data.sr(25),
                      ),
                    ],
                  ),
                  if (expanded) ...[
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: data.sy(13)),
                      child: Divider(
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.30),
                      ),
                    ),
                    if (summaries.isEmpty)
                      Text(
                        'Create and save estimates in the folders above to build your project budget.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: data.sp(11.5).clamp(10.5, 12.0),
                          height: 1.4,
                        ),
                      )
                    else
                      for (
                        int index = 0;
                        index < summaries.length;
                        index++
                      ) ...[
                        if (index > 0) SizedBox(height: data.sy(13)),
                        _BuildBudgetFolderDetails(
                          data: data,
                          summary: summaries[index],
                          formatPkr: formatPkr,
                        ),
                      ],
                    if (unavailableCount > 0) ...[
                      SizedBox(height: data.sy(13)),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: Colors.white.withValues(alpha: 0.88),
                            size: data.sr(16),
                          ),
                          SizedBox(width: data.sx(6)),
                          Expanded(
                            child: Text(
                              '$unavailableCount ${unavailableCount == 1 ? 'estimate needs' : 'estimates need'} a configured price before it can be included.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: data.sp(10).clamp(9.5, 10.5),
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BuildBudgetFolderDetails extends StatelessWidget {
  const _BuildBudgetFolderDetails({
    required this.data,
    required this.summary,
    required this.formatPkr,
  });

  final ResponsivePageData data;
  final _BuildBudgetFolderSummary summary;
  final String Function(double amount) formatPkr;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                summary.folderTitle,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(12.5).clamp(11.5, 13.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              formatPkr(summary.total),
              style: TextStyle(
                color: Colors.white,
                fontSize: data.sp(12).clamp(11.0, 12.5),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        SizedBox(height: data.sy(6)),
        for (final line in summary.lines)
          Padding(
            padding: EdgeInsets.only(bottom: data.sy(4)),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    line.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: data.sp(10.5).clamp(9.5, 11.0),
                    ),
                  ),
                ),
                SizedBox(width: data.sx(10)),
                Text(
                  line.amount == null
                      ? 'Price unavailable'
                      : formatPkr(line.amount!),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: data.sp(10.5).clamp(9.5, 11.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BuildBudgetFolderSummary {
  const _BuildBudgetFolderSummary({
    required this.folderTitle,
    required this.lines,
  });

  final String folderTitle;
  final List<_BuildBudgetEstimateLine> lines;

  double get total =>
      lines.fold<double>(0, (sum, line) => sum + (line.amount ?? 0));

  int get unavailableCount => lines.where((line) => line.amount == null).length;
}

class _BuildBudgetEstimateLine {
  const _BuildBudgetEstimateLine({required this.title, required this.amount});

  final String title;
  final double? amount;
}

enum _FolderAction { rename, duplicate }

class _BuildCategoryItem {
  const _BuildCategoryItem({
    required this.label,
    required this.description,
    required this.imageAsset,
    required this.icon,
    required this.color,
  });

  final String label;
  final String description;
  final String imageAsset;
  final IconData icon;
  final Color color;
}

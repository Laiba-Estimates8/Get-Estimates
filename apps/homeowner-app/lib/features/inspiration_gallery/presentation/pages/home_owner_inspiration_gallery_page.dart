import 'dart:async' show StreamSubscription, unawaited;
import 'package:app/features/layout_plans/presentation/widgets/plan_your_layout_button.dart';
import 'package:app/shared/models/homeowner_subcategory_visibility.dart';

import 'package:app/app/router/app_router.dart';
import 'package:app/app/router/homeowner_shell_route_names.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/images/firestore_preview_aspect_ratio.dart';
import 'package:app/shared/models/home_owner_category_map.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_session_repository.dart';
import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_presentation_support.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/support/homeowner_category_tag_contract.dart';
import 'package:app/features/inspiration_gallery/domain/support/inspiration_user_visible_tags.dart';
import 'package:app/features/inspiration_gallery/domain/support/inspiration_filter_taxonomy.dart';
import 'package:app/features/inspiration_gallery/domain/support/inspiration_description_html.dart';
import 'package:app/features/inspiration_gallery/presentation/support/homeowner_inspiration_gallery_feature_access.dart';
import 'package:app/features/inspiration_gallery/presentation/support/homeowner_inspiration_feature_access.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

String _descriptionHtmlFallback(String html, String text) {
  return adaptiveInspirationDescriptionHtml(html: html, text: text);
}

String? _defaultFlowKindForPromotedCategory(String rawCategoryId) {
  return switch (rawCategoryId.trim().toLowerCase()) {
    'main_gate' => 'mainGate',
    'entrance_door' => 'entranceDoor',
    'room_door' => 'roomDoor',
    'windows' => 'windowEstimate',
    'railings' || 'safety_grills' => 'safetyGrills',
    'kitchen_wardrobe' => 'kitchenWardrobe',
    'clothing_wardrobe' => 'clothingWardrobe',
    'aluminum_panel' => 'aluminumPanel',
    'space_designer' => 'spaceDesigner',
    'ceilings' => 'ceilings',
    'architecture' => 'exteriorPlotAll',
    _ => null,
  };
}

String _defaultFlowLabelForPromotedCategory(String rawCategoryId) {
  return switch (rawCategoryId.trim().toLowerCase()) {
    'main_gate' => 'Main Gate',
    'entrance_door' => 'Entrance Door',
    'room_door' => 'Room Door',
    'windows' => 'Windows',
    'railings' => 'Railings',
    'safety_grills' => 'Safety Grills',
    'kitchen_wardrobe' => 'Kitchen Cabinets',
    'clothing_wardrobe' => 'Clothing Wardrobe',
    'aluminum_panel' => 'Wardrobe Panels',
    'space_designer' => 'Space Designer',
    'ceilings' => 'Ceilings',
    'architecture' => 'Architecture',
    _ => '',
  };
}

class HomeOwnerInspirationGalleryPage extends StatefulWidget {
  const HomeOwnerInspirationGalleryPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerInspirationGalleryPage> createState() =>
      _HomeOwnerInspirationGalleryPageState();
}

class _HomeOwnerInspirationGalleryPageState
    extends State<HomeOwnerInspirationGalleryPage> {
  static const int _galleryPageSize = 8;
  static const String _feature = 'gallery';
  static const String _route = 'homeowner_inspiration_gallery';

  /// Matches [HomeOwnerCategoryMap] window types; used for legacy Firestore rows.
  static const _kWindowGallerySubCategoryIds = {
    'sliding_window',
    'open_hinged_window',
    'fixed_window',
  };

  static const _kWindowGallerySubCategoryOptions = <_FilterOption>[
    _FilterOption(id: 'sliding_window', label: 'Sliding'),
    _FilterOption(id: 'open_hinged_window', label: 'Hinged'),
    _FilterOption(id: 'fixed_window', label: 'Fixed'),
  ];

  /// Ceilings / Space Designer room picker (same ids as [HomeOwnerCategoryMap.ceilingsSubCategories]).
  static const _kRoomGallerySubCategoryOptions = <_FilterOption>[
    _FilterOption(id: 'kitchen', label: 'Kitchen'),
    _FilterOption(id: 'living_room', label: 'Living Room'),
    _FilterOption(id: 'bedroom', label: 'Bedroom'),
    _FilterOption(id: 'home_office', label: 'Home Office'),
    _FilterOption(id: 'bathroom', label: 'Bathroom'),
    _FilterOption(id: 'dining_room', label: 'Dining Room'),
    _FilterOption(id: 'study_room', label: 'Study Room'),
    _FilterOption(id: 'restaurant', label: 'Restaurant'),
    _FilterOption(id: 'gaming_room', label: 'Gaming Room'),
    _FilterOption(id: 'office', label: 'Office'),
    _FilterOption(id: 'attic', label: 'Attic'),
    _FilterOption(id: 'toilet', label: 'Toilet'),
  ];

  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'All';
  bool _loading = true;
  bool _refreshing = false;
  String _error = '';
  List<String> _filters = const ['All'];
  List<_GalleryItemData> _items = const [];
  Stopwatch? _galleryLoadStopwatch;
  StreamSubscription<List<InspirationGalleryItem>>? _gallerySubscription;
  bool _hasAppliedPendingFromStream = false;
  String _routeFlowKind = '';
  String _routeFlowLabel = '';
  String _routeSpaceRoomId = '';
  String _routeExteriorPlotId = '';
  String _routeCeilingRoomId = '';
  String _routeWardrobeSubCategoryId = '';

  /// `railings` | `safety_grills` from [HomeOwnerSafetyGrillsPage].
  String _routeRailingsGrillsLine = '';
  String _routeWindowTypeId = '';
  String _routeWindowMaterialType = '';
  int _routeWindowPanelCount = 0;
  bool _routeWindowEstimatesPresent = false;
  String _routeExitRouteName = '';
  bool _boardDesignMode = false;
  final Set<String> _boardSavedDesignIds = <String>{};
  ValueChanged<Map<String, dynamic>>? _onBoardDesignToggle;
  bool _routeArgsRead = false;
  InspirationProduct? _pendingRouteInspirationProduct;
  String? _pendingHomeSearchCategoryId;
  String? _pendingHomeSearchProductId;
  String? _pendingHomeSearchQuery;

  // Advanced filter state (populated via filter bottom sheet)
  String _filterCategoryId = '';
  String _filterSubCategoryId = '';
  final Set<String> _filterSelectedTags = {};

  int get _activeFilterCount =>
      (_filterCategoryId.isNotEmpty ? 1 : 0) +
      (_filterSubCategoryId.isNotEmpty ? 1 : 0) +
      _filterSelectedTags.length;

  late final ScrollController _gridScrollController;
  int _visibleItemLimit = _galleryPageSize;
  bool _loadingMore = false;
  String _paginationSignature = '';
  String _lastGalleryWarmupSignature = '';

  @override
  void initState() {
    super.initState();
    _gridScrollController = ScrollController()..addListener(_onGridScroll);
  }

  void _onGridScroll() {
    if (!_gridScrollController.hasClients || _loadingMore) return;
    if (_gridScrollController.position.extentAfter > 600) return;
    _loadNextVisibleBatch();
  }

  Future<void> _loadNextVisibleBatch() async {
    if (_loadingMore || _visibleItemLimit >= _currentFilteredTotal) return;
    setState(() => _loadingMore = true);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() {
      _visibleItemLimit = (_visibleItemLimit + _galleryPageSize).clamp(
        0,
        _currentFilteredTotal,
      );
      _loadingMore = false;
    });
  }

  int _currentFilteredTotal = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeArgsRead) return;
    _routeArgsRead = true;
    final rawRouteArgs = ModalRoute.of(context)?.settings.arguments;
    if (rawRouteArgs is Map) {
      final m = RouteArgs.fromObject(rawRouteArgs);
      _pendingHomeSearchCategoryId = RouteArgs.string(m, 'categoryId');
      _pendingHomeSearchProductId = RouteArgs.string(m, 'productId');
      _pendingHomeSearchQuery = RouteArgs.string(m, 'searchQuery');
    }
    if (rawRouteArgs is InspirationProduct) {
      _pendingRouteInspirationProduct = rawRouteArgs;
    }
    final args = RouteArgs.fromContext(context);
    _routeFlowKind = RouteArgs.string(args, 'flowKind') ?? '';
    _routeFlowLabel = RouteArgs.string(args, 'flowLabel') ?? '';
    _routeSpaceRoomId = RouteArgs.string(args, 'spaceRoomId') ?? '';
    _routeExteriorPlotId = RouteArgs.string(args, 'exteriorPlotId') ?? '';
    _routeCeilingRoomId = RouteArgs.string(args, 'ceilingRoomId') ?? '';
    _routeWardrobeSubCategoryId =
        RouteArgs.string(args, 'wardrobeSubCategoryId') ?? '';
    _routeRailingsGrillsLine =
        RouteArgs.string(args, 'railingsGrillsLine') ?? '';
    _routeWindowTypeId = RouteArgs.string(args, 'windowTypeId') ?? '';
    _routeWindowMaterialType = RouteArgs.string(args, 'materialType') ?? '';
    _routeWindowPanelCount = RouteArgs.intValue(args, 'windowPanelCount') ?? 0;
    final we = args['windowEstimates'];
    _routeWindowEstimatesPresent = we is List && we.isNotEmpty;
    _routeExitRouteName = RouteArgs.string(args, 'galleryExitRoute') ?? '';
    _boardDesignMode = RouteArgs.boolValue(args, 'boardDesignMode') ?? false;
    _boardSavedDesignIds.addAll(
      RouteArgs.stringList(args, 'boardSavedDesignIds') ?? const <String>[],
    );
    _onBoardDesignToggle =
        args['onBoardDesignToggle'] as ValueChanged<Map<String, dynamic>>?;
    _initPresetFiltersFromRoute();
    _ensureGallerySubscription();
    _loadGalleryItems();
  }

  void _ensureGallerySubscription() {
    if (_gallerySubscription != null) {
      return;
    }
    _gallerySubscription =
        HomeownerInspirationGalleryFeatureAccess.watchGalleryItems().listen(
          (items) {
            final mapped = _galleryItemsFromEntities(items);
            _applyLoadedItems(
              mapped,
              applyPending: !_hasAppliedPendingFromStream,
            );
            _hasAppliedPendingFromStream = true;
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _refreshing = false;
              if (_items.isEmpty) {
                _error = 'Failed to load inspiration gallery.';
              }
            });
          },
        );
  }

  /// Seeds filter chips immediately from route arguments so the user sees
  /// their context (e.g. "Aluminum", "Windows") before items finish loading.
  void _initPresetFiltersFromRoute() {
    final matFamily = _windowMaterialFamily(_routeWindowMaterialType);

    if (_routeFlowKind == 'windowEstimate' || _routeWindowEstimatesPresent) {
      _filterCategoryId = 'windows';
      if (matFamily == 'aluminum') {
        _filterSelectedTags.add('Aluminum');
      } else if (matFamily == 'upvc') {
        _filterSelectedTags.add('UPVC');
      }
    } else if (_routeFlowKind == 'safetyGrills') {
      _filterCategoryId = _routeRailingsGrillsLine == 'safety_grills'
          ? 'safety_grills'
          : 'railings';
    } else if (_routeFlowKind == 'mainGate' ||
        _routeFlowKind == 'entranceDoor' ||
        _routeFlowKind == 'roomDoor') {
      _filterCategoryId = _doorsGateSubCategoryForRoute(_routeFlowKind)!;
    } else if (_routeFlowKind == 'aluminumPanel') {
      _filterCategoryId = 'aluminum_panel';
    } else if (_routeFlowKind == 'kitchenWardrobe' ||
        _routeFlowKind == 'clothingWardrobe') {
      _filterCategoryId = _routeFlowKind == 'kitchenWardrobe'
          ? 'kitchen_wardrobe'
          : 'clothing_wardrobe';
      if (_routeFlowLabel.isNotEmpty) _filterSelectedTags.add(_routeFlowLabel);
    } else if (_routeFlowKind == 'spaceDesigner') {
      _filterCategoryId = 'space_designer';
      if (_routeSpaceRoomId.isNotEmpty) {
        _filterSubCategoryId = _routeSpaceRoomId;
      }
      if (_routeFlowLabel.isNotEmpty) _filterSelectedTags.add(_routeFlowLabel);
    } else if (_routeFlowKind == 'exteriorPlot') {
      _filterCategoryId = 'architecture';
      if (_routeFlowLabel.isNotEmpty) _filterSelectedTags.add(_routeFlowLabel);
    } else if (_routeFlowKind == 'exteriorPlotAll') {
      _filterCategoryId = 'architecture';
      // Show full exterior pool; optional label from custom plot entry is display-only.
    } else if (_routeFlowKind == 'ceilings') {
      _filterCategoryId = 'ceilings';
      if (_routeCeilingRoomId.isNotEmpty) {
        _filterSubCategoryId = _routeCeilingRoomId;
      }
      if (_routeFlowLabel.isNotEmpty) _filterSelectedTags.add(_routeFlowLabel);
    }
  }

  bool _matchesCeilingSelection(
    _GalleryItemData item,
    String flowLabel,
    String ceilingRoomId,
  ) {
    if (item.categoryId.isNotEmpty && item.categoryId != 'ceilings') {
      return false;
    }
    if (flowLabel.isNotEmpty) {
      final lower = flowLabel.toLowerCase();
      if (item.allTags.any((t) => t.toLowerCase() == lower)) {
        return true;
      }
    }
    if (ceilingRoomId.isNotEmpty) {
      final needle = 'ceiling_room:$ceilingRoomId'.toLowerCase();
      if (item.allTags.any((t) => t.toLowerCase() == needle)) {
        return true;
      }
      if (item.subCategoryId == ceilingRoomId) {
        return true;
      }
    }
    return false;
  }

  bool _matchesSpaceSelection(
    _GalleryItemData item,
    String flowLabel,
    String spaceRoomId,
  ) {
    if (item.categoryId.isNotEmpty && item.categoryId != 'space_designer') {
      return false;
    }
    if (flowLabel.isNotEmpty) {
      final lower = flowLabel.toLowerCase();
      if (item.allTags.any((t) => t.toLowerCase() == lower)) {
        return true;
      }
    }
    if (spaceRoomId.isNotEmpty) {
      final needle = 'space_room:$spaceRoomId'.toLowerCase();
      if (item.allTags.any((t) => t.toLowerCase() == needle)) {
        return true;
      }
      if (item.subCategoryId == spaceRoomId) {
        return true;
      }
    }
    return false;
  }

  bool _matchesExteriorPlotSelection(
    _GalleryItemData item,
    String flowLabel,
    String exteriorPlotId,
  ) {
    if (flowLabel.isNotEmpty) {
      final lower = flowLabel.toLowerCase();
      if (item.allTags.any((t) => t.toLowerCase() == lower)) {
        return true;
      }
    }
    if (exteriorPlotId.isNotEmpty) {
      final needle = 'exterior_plot:$exteriorPlotId'.toLowerCase();
      if (item.allTags.any((t) => t.toLowerCase() == needle)) {
        return true;
      }
    }
    return false;
  }

  /// Union of all standard exterior plot tags (used for [exteriorPlotAll] flow).
  static const _kExteriorPlotSizeLabels = {
    '5 marla',
    '8 marla',
    '10 marla',
    '1 kanal',
    '2 kanal',
  };

  bool _matchesAnyExteriorPlotItem(_GalleryItemData item) {
    for (final t in item.allTags) {
      final lower = t.toLowerCase().trim();
      if (lower == 'exterior') return true;
      if (lower.startsWith('exterior_plot:')) return true;
      if (_kExteriorPlotSizeLabels.contains(lower)) return true;
    }
    final title = item.title.toLowerCase();
    for (final s in _kExteriorPlotSizeLabels) {
      if (title.contains(s)) return true;
    }
    return false;
  }

  bool get _isArchitectureGalleryRoute =>
      _routeFlowKind == 'exteriorPlot' || _routeFlowKind == 'exteriorPlotAll';

  bool _isArchitectureGalleryItem(_GalleryItemData item) =>
      inspirationRowIsArchitectureCategory(
        categoryId: item.categoryId,
        allTags: item.allTags,
      );

  /// Architecture remains available only through its home category route.
  List<_GalleryItemData> _poolForCurrentRoute(List<_GalleryItemData> mapped) =>
      _isArchitectureGalleryRoute
      ? mapped
      : mapped.where((item) => !_isArchitectureGalleryItem(item)).toList();

  String? _doorsGateSubCategoryForRoute(String? flowKind) {
    return switch (flowKind) {
      'mainGate' => HomeOwnerCategoryMap.mainGate.id,
      'entranceDoor' => HomeOwnerCategoryMap.entranceDoor.id,
      'roomDoor' => HomeOwnerCategoryMap.roomDoor.id,
      _ => null,
    };
  }

  bool _matchesDoorsGateSubCategory(
    _GalleryItemData item,
    String subCategoryId,
  ) {
    return item.categoryId == subCategoryId ||
        (item.categoryId == 'doors_gate' &&
            item.subCategoryId == subCategoryId);
  }

  bool _matchesWardrobeSelection(
    _GalleryItemData item,
    String flowKind,
    String flowLabel,
    String wardrobeSubCategoryId,
  ) {
    final directCategoryId = switch (flowKind) {
      'kitchenWardrobe' => 'kitchen_cabinets',
      'clothingWardrobe' => 'clothing_wardrobe',
      _ => '',
    };
    if (directCategoryId.isNotEmpty &&
        item.categoryId.toLowerCase() == directCategoryId) {
      return true;
    }
    if (flowLabel.isNotEmpty) {
      final lower = flowLabel.toLowerCase();
      if (item.allTags.any((t) => t.toLowerCase() == lower)) return true;
    }
    if (wardrobeSubCategoryId.isNotEmpty) {
      final needle = 'wardrobe_subcat:$wardrobeSubCategoryId'.toLowerCase();
      if (item.allTags.any((t) => t.toLowerCase() == needle)) return true;
    }
    if (flowKind == 'kitchenWardrobe' || flowKind == 'clothingWardrobe') {
      final flowNeedle = 'wardrobe_flow:$flowKind'.toLowerCase();
      if (item.allTags.any((t) => t.toLowerCase() == flowNeedle)) return true;
    }
    return false;
  }

  bool _matchesAluminumPanelSelection(
    _GalleryItemData item,
    String wardrobeSubCategoryId,
  ) {
    final categoryId = item.categoryId.trim().toLowerCase();
    final subCategoryId = item.subCategoryId.trim().toLowerCase();

    // Category metadata is the source of truth for the Wardrobe Panels route.
    // Do this before scanning search/display tags: many valid uploads have
    // descriptive tags but no `wardrobe_subcat:*` tag at all.
    if (categoryId == 'wardrobe_panels' || categoryId == 'aluminum_panel') {
      return subCategoryId != 'kitchen_wardrobe' &&
          subCategoryId != 'clothing_wardrobe';
    }
    if (categoryId.isEmpty &&
        item.category.trim().toLowerCase() == 'wardrobe panels') {
      return true;
    }

    // Tag matching remains a compatibility fallback only for legacy rows
    // that do not carry a usable category ID.
    if (categoryId.isNotEmpty) return false;
    final id = wardrobeSubCategoryId.trim().isEmpty
        ? 'aluminum_panel'
        : wardrobeSubCategoryId.trim();
    final needle = 'wardrobe_subcat:$id'.toLowerCase();
    return item.allTags.any((t) => t.toLowerCase() == needle);
  }

  /// Matches [railings] / [safety_grills] from the Railings & Grills hub.
  /// Prefers [subCategoryId]; falls back to legacy `railings_line:*` tags.
  bool _matchesRailingsGrillsLine(_GalleryItemData item) {
    final line = _routeRailingsGrillsLine.trim().toLowerCase();
    if (line.isEmpty) return true;

    final categoryId = item.categoryId.trim().toLowerCase();
    final subCategoryId = item.subCategoryId.trim().toLowerCase();
    if (categoryId == line) return true;
    if (subCategoryId == line) return true;
    if (line == 'railings' &&
        (categoryId == 'railings_grills' || categoryId == 'railings')) {
      return true;
    }
    if (line == 'safety_grills' &&
        (categoryId == 'railings_grills' || categoryId == 'safety_grills')) {
      return true;
    }

    final needle = 'railings_line:$line';
    if (item.allTags.any((t) => t.toLowerCase() == needle)) return true;
    if (item.tag.trim().toLowerCase() == needle) return true;

    return false;
  }

  /// Normalizes route / chip material to [upvc], [aluminum], or null (no filter).
  String? _windowMaterialFamily(String materialType) {
    final m = materialType.trim().toUpperCase();
    if (m.isEmpty) return null;
    if (m.contains('UPVC') || m.contains('PVC-U') || m.contains('PVCU')) {
      return 'upvc';
    }
    if (m.contains('ALUM')) {
      return 'aluminum';
    }
    return null;
  }

  bool _rawTextImpliesUpvc(String raw) {
    final t = raw.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    if (t.isEmpty) return false;
    if (t == 'upvc' || t == 'pvcu') return true;
    if (t.contains('upvc')) return true;
    return false;
  }

  bool _rawTextImpliesAluminum(String raw) {
    final t = raw.toLowerCase();
    return t.contains('aluminum') || t.contains('aluminium');
  }

  bool _itemHasWindowMaterial(_GalleryItemData item, String family) {
    bool scan(String? s) {
      if (s == null || s.isEmpty) return false;
      return family == 'upvc'
          ? _rawTextImpliesUpvc(s)
          : _rawTextImpliesAluminum(s);
    }

    if (item.allTags.any((t) => scan(t))) return true;
    if (scan(item.tag)) return true;
    if (scan(item.category)) return true;
    if (scan(item.subCategory)) return true;
    return false;
  }

  bool _itemHasExplicitUpvcAnywhere(_GalleryItemData item) {
    bool one(String? s) => s != null && s.isNotEmpty && _rawTextImpliesUpvc(s);
    if (item.allTags.any(one)) return true;
    return one(item.tag) ||
        one(item.category) ||
        one(item.subCategory) ||
        one(item.title) ||
        one(item.description);
  }

  bool _itemHasExplicitAluminumAnywhere(_GalleryItemData item) {
    bool one(String? s) =>
        s != null && s.isNotEmpty && _rawTextImpliesAluminum(s);
    if (item.allTags.any(one)) return true;
    return one(item.tag) ||
        one(item.category) ||
        one(item.subCategory) ||
        one(item.title) ||
        one(item.description);
  }

  /// When the catalog row has no material tags, keep it visible; exclude only
  /// rows that explicitly advertise the *other* material than the estimate flow.
  bool _windowMaterialMatchesRoute(_GalleryItemData item, String materialType) {
    final family = _windowMaterialFamily(materialType);
    if (family == null) return true;
    if (_itemHasWindowMaterial(item, family)) return true;
    final hasU = _itemHasExplicitUpvcAnywhere(item);
    final hasA = _itemHasExplicitAluminumAnywhere(item);
    if (!hasU && !hasA) return true;
    if (family == 'upvc') return !(hasA && !hasU);
    if (family == 'aluminum') return !(hasU && !hasA);
    return true;
  }

  /// True when this row is meant for the Windows inspiration scope (Firestore
  /// sometimes omits [categoryId] but sets [category] or window_* tags).
  bool _isWindowsGalleryItem(_GalleryItemData item) {
    final sid = item.subCategoryId.toLowerCase().trim();
    if (_kWindowGallerySubCategoryIds.contains(sid)) return true;

    final cid = item.categoryId.toLowerCase().trim();
    if (cid == 'windows' || cid == 'window') return true;

    final c = item.category.toLowerCase();
    if (c.contains('window')) return true;

    final tl = item.title.toLowerCase();
    if (tl.contains('window')) return true;

    return item.allTags.any((t) {
      final x = t.toLowerCase();
      return x == 'windows' ||
          x == 'window' ||
          x.startsWith('window_type:') ||
          x.startsWith('window_panels:') ||
          x.contains('single glaze') ||
          x.contains('double glaze');
    });
  }

  /// Chip label from route vs tag string on a document (case / uPVC aliases).
  bool _filterChipMatchesTag(String docTag, String chipLabel) {
    if (docTag == chipLabel) return true;
    if (docTag.toLowerCase() == chipLabel.toLowerCase()) return true;
    final chip = chipLabel.trim();
    final chipNorm = chip.toUpperCase().replaceAll(RegExp(r'[\s_-]'), '');
    if (chipNorm.contains('UPVC') || _rawTextImpliesUpvc(chip)) {
      return _rawTextImpliesUpvc(docTag);
    }
    if (chipNorm.contains('ALUM') || _rawTextImpliesAluminum(chip)) {
      return _rawTextImpliesAluminum(docTag);
    }
    return false;
  }

  bool _matchesRailingsGrillsItem(_GalleryItemData item) {
    final categoryId = item.categoryId.trim().toLowerCase();
    if (!const {
      'railings_grills',
      'railings',
      'safety_grills',
    }.contains(categoryId)) {
      return false;
    }
    return _matchesRailingsGrillsLine(item);
  }

  bool _matchesWindowSelection(
    _GalleryItemData item,
    String windowTypeId,
    String materialType,
    int panelCount,
  ) {
    if (!_isWindowsGalleryItem(item)) return false;

    if (!_windowMaterialMatchesRoute(item, materialType)) {
      return false;
    }

    if (windowTypeId.isNotEmpty) {
      final needle = 'window_type:$windowTypeId'.toLowerCase();
      final typeTags = item.allTags
          .map((t) => t.toLowerCase())
          .where((t) => t.startsWith('window_type:'))
          .toList();
      if (typeTags.isNotEmpty &&
          !item.allTags.any((t) => t.toLowerCase() == needle)) {
        return false;
      }
    }

    if (panelCount >= 1) {
      final hasPanelTag = item.allTags.any(
        (t) => t.toLowerCase().startsWith('window_panels:'),
      );
      if (hasPanelTag) {
        final needle = 'window_panels:$panelCount'.toLowerCase();
        if (!item.allTags.any((t) => t.toLowerCase() == needle)) {
          return false;
        }
      }
    }

    return true;
  }

  /// Strict route match → loose window rows → all active rows (window flow).
  /// Ensures clearing filters can still show items when Firestore metadata is thin.
  List<_GalleryItemData> _windowEstimateDisplayPool(
    List<_GalleryItemData> source,
  ) {
    final strict = source
        .where(
          (item) => _matchesWindowSelection(
            item,
            _routeWindowTypeId,
            _routeWindowMaterialType,
            _routeWindowPanelCount,
          ),
        )
        .toList();
    if (strict.isNotEmpty) return strict;
    final loose = source
        .where(
          (item) =>
              _isWindowsGalleryItem(item) &&
              _windowMaterialMatchesRoute(item, _routeWindowMaterialType),
        )
        .toList();
    if (loose.isNotEmpty) return loose;
    return List<_GalleryItemData>.from(source);
  }

  List<_FilterOption> get _categoryOptions {
    if (_isArchitectureGalleryRoute) {
      return const [_FilterOption(id: 'architecture', label: 'Architecture')];
    }
    return const [
      _FilterOption(id: 'main_gate', label: 'Main Gates'),
      _FilterOption(id: 'entrance_door', label: 'Entrance Doors'),
      _FilterOption(id: 'room_door', label: 'Room Doors'),
      _FilterOption(id: 'windows', label: 'Windows'),
      _FilterOption(id: 'railings', label: 'Railings'),
      _FilterOption(id: 'safety_grills', label: 'Safety Grills'),
      _FilterOption(id: 'kitchen_wardrobe', label: 'Kitchen Cabinets'),
      _FilterOption(id: 'clothing_wardrobe', label: 'Clothing Wardrobe'),
      _FilterOption(id: 'aluminum_panel', label: 'Wardrobe Panels'),
      _FilterOption(id: 'space_designer', label: 'Space Designer'),
      _FilterOption(id: 'ceilings', label: 'Ceilings'),
    ];
  }

  List<_FilterOption> _subCategoryOptionsFor(String categoryId) {
    switch (categoryId) {
      case 'windows':
        return _kWindowGallerySubCategoryOptions;
      case 'space_designer':
      case 'ceilings':
        return _kRoomGallerySubCategoryOptions
            .where(
              (option) => isHomeownerSubcategoryVisible(categoryId, option.id),
            )
            .toList(growable: false);
      default:
        return const [];
    }
  }

  String _promotedCategoryId(String categoryId, String subCategoryId) {
    switch (categoryId) {
      case 'doors_gate':
        if (subCategoryId == 'main_gate' ||
            subCategoryId == 'entrance_door' ||
            subCategoryId == 'room_door') {
          return subCategoryId;
        }
        break;
      case HomeOwnerCategoryMap.railingsGrillsHubCategoryId:
      case HomeOwnerCategoryMap.legacyRailingsGrillsHubCategoryId:
        if (subCategoryId == 'railings' || subCategoryId == 'safety_grills') {
          return subCategoryId;
        }
        break;
      case 'wardrobe_panels':
        if (subCategoryId == 'kitchen_wardrobe' ||
            subCategoryId == 'clothing_wardrobe' ||
            subCategoryId == 'aluminum_panel') {
          return subCategoryId;
        }
        break;
    }
    return categoryId;
  }

  bool _matchesPromotedCategory(
    _GalleryItemData item,
    String promotedCategoryId,
  ) => HomeownerCategoryTagContract.matchesPromotedCategory(
    promotedCategoryId: promotedCategoryId,
    categoryId: item.categoryId,
    subCategoryId: item.subCategoryId,
    tags: item.allTags,
  );

  bool _matchesFilterSubcategory(_GalleryItemData item, String selected) {
    String normalized(String value) => value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ');

    final needle = normalized(selected);
    if (needle.isEmpty) return true;
    if (normalized(item.subCategoryId) == needle ||
        normalized(item.subCategory) == needle) {
      return true;
    }
    return item.allTags.any((tag) => normalized(tag) == needle);
  }

  ({String categoryId, String subCategoryId, Set<String> tags})
  _routePresetFilters(
    List<_GalleryItemData> scopedItems,
    Set<String> availableTags,
  ) {
    final categoryIds = scopedItems
        .map((e) => e.categoryId.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final subCategoryIds = scopedItems
        .map((e) => e.subCategoryId.trim())
        .where((e) => e.isNotEmpty)
        .toSet();

    String categoryId = '';
    String subCategoryId = '';
    final tags = <String>{};

    // Keep selected category aligned with the current routed flow.
    if (categoryIds.length == 1) {
      categoryId = categoryIds.first;
    } else if (_routeFlowKind == 'windowEstimate' &&
        categoryIds.contains('windows')) {
      categoryId = 'windows';
    } else if (_routeFlowKind == 'safetyGrills' &&
        categoryIds.any(HomeOwnerCategoryMap.isRailingsGrillsHubCategoryId)) {
      categoryId = HomeOwnerCategoryMap.railingsGrillsHubCategoryId;
    } else if ((_routeFlowKind == 'aluminumPanel' ||
            _routeFlowKind == 'kitchenWardrobe' ||
            _routeFlowKind == 'clothingWardrobe') &&
        categoryIds.contains('wardrobe_panels')) {
      categoryId = 'wardrobe_panels';
    } else if (_routeFlowKind == 'ceilings' &&
        categoryIds.contains('ceilings')) {
      categoryId = 'ceilings';
    } else if (_routeFlowKind == 'spaceDesigner' &&
        categoryIds.contains('space_designer')) {
      categoryId = 'space_designer';
    }

    if (subCategoryIds.length == 1) {
      subCategoryId = subCategoryIds.first;
    } else if (_routeWardrobeSubCategoryId.isNotEmpty &&
        subCategoryIds.contains(_routeWardrobeSubCategoryId)) {
      subCategoryId = _routeWardrobeSubCategoryId;
    } else if (_routeCeilingRoomId.isNotEmpty &&
        subCategoryIds.contains(_routeCeilingRoomId)) {
      subCategoryId = _routeCeilingRoomId;
    } else if (_routeSpaceRoomId.isNotEmpty &&
        subCategoryIds.contains(_routeSpaceRoomId)) {
      subCategoryId = _routeSpaceRoomId;
    } else {
      final doorsSub = _doorsGateSubCategoryForRoute(_routeFlowKind);
      if (doorsSub != null && subCategoryIds.contains(doorsSub)) {
        subCategoryId = doorsSub;
      } else if (_routeRailingsGrillsLine.isNotEmpty &&
          subCategoryIds.contains(_routeRailingsGrillsLine)) {
        subCategoryId = _routeRailingsGrillsLine;
      }
    }

    if (_routeFlowLabel.isNotEmpty &&
        isInspirationUserVisibleTag(_routeFlowLabel) &&
        availableTags.contains(_routeFlowLabel)) {
      tags.add(_routeFlowLabel);
    }
    if (_routeWindowMaterialType.isNotEmpty) {
      final mat = _routeWindowMaterialType.trim();
      final fam = _windowMaterialFamily(mat);
      if (fam == 'upvc') {
        final upvcMatch = availableTags.firstWhere(
          (t) => _rawTextImpliesUpvc(t),
          orElse: () => '',
        );
        if (upvcMatch.isNotEmpty) tags.add(upvcMatch);
      } else if (fam == 'aluminum') {
        final aluminumMatch = availableTags.firstWhere(
          (t) => _rawTextImpliesAluminum(t),
          orElse: () => '',
        );
        if (aluminumMatch.isNotEmpty) tags.add(aluminumMatch);
      }
    }

    final promotedCategoryId = _promotedCategoryId(categoryId, subCategoryId);
    final promotedUsesSubCategory = promotedCategoryId == categoryId;
    return (
      categoryId: promotedCategoryId,
      subCategoryId: promotedUsesSubCategory ? subCategoryId : '',
      tags: tags,
    );
  }

  // ── Gallery loading ──────────────────────────────────────────────────────────

  List<_GalleryItemData> _galleryItemsFromEntities(
    List<InspirationGalleryItem> items,
  ) {
    return items
        .map(
          (item) => _GalleryItemData(
            id: item.localId,
            title: item.title,
            tag: item.tag,
            allTags: item.allTags,
            displayTags: item.displayTags,
            description: item.description,
            descriptionHtml: _descriptionHtmlFallback(
              (item.sourcePayload['descriptionHtml'] ?? '').toString(),
              item.description,
            ),
            imageUrl: item.heroImageUrl,
            fallbackImageUrl: item.fallbackImageUrl,
            galleryImageUrls: item.galleryImageUrls,
            arModelUrl:
                (item.sourcePayload['arModelUrl'] ??
                        item.sourcePayload['ar_model_url'] ??
                        '')
                    .toString()
                    .trim(),
            architectureImageKinds: item.architectureImageKinds,
            architectureLayoutLocked: item.architectureLayoutLocked,
            sourcePayload: item.sourcePayload,
            category: item.category,
            categoryId: item.categoryId,
            subCategory: item.subCategory,
            subCategoryId: item.subCategoryId,
            productId: item.productId ?? '',
            initialAspectRatio: item.aspectRatio,
          ),
        )
        .toList(growable: false);
  }

  /// Applies [mapped] items to display state and updates filters/tags.
  /// [applyPending] should be true only on the first (immediate) call so
  /// pending home-search context is consumed exactly once.
  void _applyLoadedItems(
    List<_GalleryItemData> mapped, {
    required bool applyPending,
  }) {
    if (!mounted) return;

    final pool = _poolForCurrentRoute(mapped);

    final isSpaceDesigner = _routeFlowKind == 'spaceDesigner';
    final isExteriorPlot = _routeFlowKind == 'exteriorPlot';
    final isExteriorPlotAllRoute = _routeFlowKind == 'exteriorPlotAll';
    final isCeilings = _routeFlowKind == 'ceilings';
    final isWardrobeFlow =
        _routeFlowKind == 'kitchenWardrobe' ||
        _routeFlowKind == 'clothingWardrobe';
    final isSafetyGrillsRoute = _routeFlowKind == 'safetyGrills';
    final doorsGateSubCategoryId = _doorsGateSubCategoryForRoute(
      _routeFlowKind,
    );
    final scopedWindow =
        _routeFlowKind == 'windowEstimate' || _routeWindowEstimatesPresent;
    final isAluminumPanelRoute = _routeFlowKind == 'aluminumPanel';
    final scopedAluminum = isAluminumPanelRoute;

    final strictScoped =
        isSpaceDesigner &&
            (_routeFlowLabel.isNotEmpty || _routeSpaceRoomId.isNotEmpty)
        ? mapped
              .where(
                (item) => _matchesSpaceSelection(
                  item,
                  _routeFlowLabel,
                  _routeSpaceRoomId,
                ),
              )
              .toList()
        : isExteriorPlot &&
              (_routeFlowLabel.isNotEmpty || _routeExteriorPlotId.isNotEmpty)
        ? mapped
              .where(
                (item) => _matchesExteriorPlotSelection(
                  item,
                  _routeFlowLabel,
                  _routeExteriorPlotId,
                ),
              )
              .toList()
        : isExteriorPlotAllRoute
        ? mapped.where(_matchesAnyExteriorPlotItem).toList()
        : isCeilings &&
              (_routeFlowLabel.isNotEmpty || _routeCeilingRoomId.isNotEmpty)
        ? mapped
              .where(
                (item) => _matchesCeilingSelection(
                  item,
                  _routeFlowLabel,
                  _routeCeilingRoomId,
                ),
              )
              .toList()
        : isWardrobeFlow &&
              (_routeFlowLabel.isNotEmpty ||
                  _routeWardrobeSubCategoryId.isNotEmpty)
        ? mapped
              .where(
                (item) => _matchesWardrobeSelection(
                  item,
                  _routeFlowKind,
                  _routeFlowLabel,
                  _routeWardrobeSubCategoryId,
                ),
              )
              .toList()
        : isSafetyGrillsRoute
        ? mapped.where((item) => _matchesRailingsGrillsItem(item)).toList()
        : doorsGateSubCategoryId != null
        ? mapped
              .where(
                (item) =>
                    _matchesDoorsGateSubCategory(item, doorsGateSubCategoryId),
              )
              .toList()
        : scopedWindow
        ? _windowEstimateDisplayPool(mapped)
        : scopedAluminum
        ? mapped
              .where(
                (item) => _matchesAluminumPanelSelection(
                  item,
                  _routeWardrobeSubCategoryId,
                ),
              )
              .toList()
        : pool;
    final usedRouteFallback = strictScoped.isEmpty && pool.isNotEmpty;
    final scoped = usedRouteFallback ? pool : strictScoped;

    final tagSet = <String>{};
    for (final item in scoped) {
      for (final t in item.allTags) {
        if (scopedWindow && _rawTextImpliesUpvc(t)) continue;
        if (isInspirationUserVisibleTag(t)) tagSet.add(t);
      }
      if ((!scopedWindow || !_rawTextImpliesUpvc(item.tag)) &&
          isInspirationUserVisibleTag(item.tag)) {
        tagSet.add(item.tag);
      }
    }
    final availableTags = tagSet.toList()..sort();
    final preset = _routePresetFilters(scoped, tagSet);

    var nextFilter = _activeFilter;
    if (!isInspirationUserVisibleTag(nextFilter) && nextFilter != 'All') {
      nextFilter = 'All';
    }
    if (isSpaceDesigner &&
        (_routeFlowLabel.isNotEmpty || _routeSpaceRoomId.isNotEmpty)) {
      nextFilter =
          (_routeFlowLabel.isNotEmpty &&
              isInspirationUserVisibleTag(_routeFlowLabel) &&
              tagSet.contains(_routeFlowLabel))
          ? _routeFlowLabel
          : 'All';
    } else if (isExteriorPlot &&
        (_routeFlowLabel.isNotEmpty || _routeExteriorPlotId.isNotEmpty)) {
      nextFilter =
          (_routeFlowLabel.isNotEmpty &&
              isInspirationUserVisibleTag(_routeFlowLabel) &&
              tagSet.contains(_routeFlowLabel))
          ? _routeFlowLabel
          : 'All';
    } else if (isExteriorPlotAllRoute) {
      nextFilter = 'All';
    } else if (isCeilings &&
        (_routeFlowLabel.isNotEmpty || _routeCeilingRoomId.isNotEmpty)) {
      nextFilter =
          (_routeFlowLabel.isNotEmpty &&
              isInspirationUserVisibleTag(_routeFlowLabel) &&
              tagSet.contains(_routeFlowLabel))
          ? _routeFlowLabel
          : 'All';
    } else if (isWardrobeFlow &&
        (_routeFlowLabel.isNotEmpty ||
            _routeWardrobeSubCategoryId.isNotEmpty)) {
      nextFilter =
          (_routeFlowLabel.isNotEmpty &&
              isInspirationUserVisibleTag(_routeFlowLabel) &&
              tagSet.contains(_routeFlowLabel))
          ? _routeFlowLabel
          : 'All';
    } else if (isSafetyGrillsRoute || scopedWindow || scopedAluminum) {
      nextFilter = 'All';
    } else if (nextFilter != 'All' &&
        (!tagSet.contains(nextFilter) ||
            !isInspirationUserVisibleTag(nextFilter))) {
      nextFilter = 'All';
    }

    InspirationRepository.replaceAll([
      for (final e in mapped)
        if (!inspirationRowIsArchitectureCategory(
          categoryId: e.categoryId,
          allTags: e.allTags,
        ))
          InspirationProduct(
            id: e.id,
            title: e.title,
            imageUrl: (e.imageUrl ?? '').trim(),
            category: e.category,
            subcategory: e.subCategory,
            categoryId: e.categoryId,
            subCategoryId: e.subCategoryId,
            allTags: e.allTags,
            tag: e.tag,
            displayTags: e.displayTags,
            description: e.description,
            galleryImageUrls: e.galleryImageUrls,
            productId: e.productId,
            fallbackImageUrl: (e.fallbackImageUrl ?? '').trim(),
          ),
    ]);

    // Consume pending state only once (first render).
    final pendingProduct = applyPending
        ? _pendingRouteInspirationProduct
        : null;
    final pendingHomeCat = applyPending ? _pendingHomeSearchCategoryId : null;
    final pendingHomePid = applyPending ? _pendingHomeSearchProductId : null;
    final pendingHomeQuery = applyPending ? _pendingHomeSearchQuery : null;
    if (applyPending) {
      _pendingRouteInspirationProduct = null;
      _pendingHomeSearchCategoryId = null;
      _pendingHomeSearchProductId = null;
      _pendingHomeSearchQuery = null;
    }

    setState(() {
      _items = _isArchitectureGalleryRoute ? mapped : pool;
      _filters = ['All', ...availableTags];
      _activeFilter = nextFilter;
      _loading = false;

      if (usedRouteFallback) {
        _filterCategoryId = '';
        _filterSubCategoryId = '';
        _filterSelectedTags.clear();
      }

      if (_activeFilterCount == 0 &&
          (preset.categoryId.isNotEmpty ||
              preset.subCategoryId.isNotEmpty ||
              preset.tags.isNotEmpty)) {
        _filterCategoryId = preset.categoryId;
        _filterSubCategoryId = preset.subCategoryId;
        _filterSelectedTags
          ..clear()
          ..addAll(preset.tags.where(isInspirationUserVisibleTag));
      }

      if (pendingHomeCat != null && pendingHomeCat.isNotEmpty) {
        final normalized =
            pendingHomeCat ==
                HomeOwnerCategoryMap.legacyRailingsGrillsHubCategoryId
            ? HomeOwnerCategoryMap.railingsGrillsHubCategoryId
            : pendingHomeCat;
        if (normalized.toLowerCase() != 'architecture') {
          _filterCategoryId = normalized;
        }
      }
      if (pendingHomeQuery != null && pendingHomeQuery.isNotEmpty) {
        _searchController.text = pendingHomeQuery;
      }
      if (pendingHomePid != null && pendingHomePid.isNotEmpty) {
        final lookupPool = _isArchitectureGalleryRoute ? mapped : pool;
        for (final e in lookupPool) {
          if (e.id == pendingHomePid) {
            _searchController.text = e.title;
            break;
          }
        }
      }
      if (pendingProduct != null) {
        _searchController.text = pendingProduct.title;
      }
    });

    final loadSw = _galleryLoadStopwatch;
    HomeownerLogger.info('gallery_render_ready', <String, Object?>{
      'feature': _feature,
      'route': _route,
      'traceId': HomeownerLogger.ensureTraceId('gallery'),
      'durationMs': loadSw?.elapsedMilliseconds ?? 0,
      'itemCount': _items.length,
      'filterCount': _filters.length,
    });

    // Prefetch only the first visible rows (http, gs://, base64). The backing
    // cache can contain thousands of records, so building a URI list for the
    // complete catalog here defeats the gallery's incremental rendering and
    // can keep duplicate warm-up work ahead of the image the user is viewing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uris = (_isArchitectureGalleryRoute ? mapped : scoped)
          .take(_galleryPageSize)
          .map((e) => e.imageUrl ?? '')
          .where((u) => u.trim().isNotEmpty)
          .toList(growable: false);
      if (uris.isEmpty) return;
      final warmupSignature = uris.join('|');
      if (warmupSignature == _lastGalleryWarmupSignature) return;
      _lastGalleryWarmupSignature = warmupSignature;
      HomeownerLogger.info('gallery_precache_start', <String, Object?>{
        'feature': _feature,
        'route': _route,
        'traceId': HomeownerLogger.ensureTraceId('gallery'),
        'imageCount': uris.length,
        'limit': 3,
      });
      unawaited(
        warmInspirationGalleryUris(context, uris, limit: 3)
            .then(
              (_) => HomeownerLogger.info(
                'gallery_precache_success',
                <String, Object?>{
                  'feature': _feature,
                  'route': _route,
                  'traceId': HomeownerLogger.ensureTraceId('gallery'),
                  'durationMs': loadSw?.elapsedMilliseconds ?? 0,
                  'imageCount': uris.length,
                },
              ),
            )
            .catchError((Object e, StackTrace st) {
              HomeownerLogger.error(
                'gallery_precache_error',
                <String, Object?>{
                  'feature': _feature,
                  'route': _route,
                  'traceId': HomeownerLogger.ensureTraceId('gallery'),
                  'errorType': e.runtimeType.toString(),
                  'imageCount': uris.length,
                },
                error: e,
                stackTrace: st,
              );
              if (mounted && _lastGalleryWarmupSignature == warmupSignature) {
                _lastGalleryWarmupSignature = '';
              }
            }),
      );
    });
  }

  Future<void> _loadGalleryItems({bool forceRefresh = false}) async {
    final sw = Stopwatch()..start();
    _galleryLoadStopwatch = sw;
    HomeownerLogger.repositoryLoadStart(
      feature: _feature,
      route: _route,
      operation: 'loadGalleryItems',
      traceId: HomeownerLogger.ensureTraceId('gallery'),
      fields: <String, Object?>{
        'forceRefresh': forceRefresh,
        'isArchitectureGalleryRoute': _isArchitectureGalleryRoute,
      },
    );

    try {
      // ── Fast path: local cache exists ────────────────────────────────────
      // Render what we have immediately, then check staleness off-screen in
      // the background. The stream subscription will push updated items once
      // the background refresh writes to SQLite.
      if (!forceRefresh && _items.isNotEmpty) {
        if (mounted) setState(() => _error = '');
        unawaited(_backgroundStalenessRefresh(sw));
        return;
      }

      // ── Cold-start path: nothing in memory yet ────────────────────────────
      // Show whatever is in SQLite immediately (zero network wait), then let
      // refreshGalleryItems fill in / update the cache in the background.
      if (mounted) {
        setState(() {
          _error = '';
          _loading = true;
        });
      }

      // Seed from local SQLite first so the grid can render while Firestore
      // is still being fetched.
      final cached =
          await HomeownerInspirationGalleryFeatureAccess.getCachedGalleryItems();
      if (cached.isNotEmpty && mounted) {
        if (!_hasAppliedPendingFromStream) {
          _applyLoadedItems(
            _galleryItemsFromEntities(cached),
            applyPending: true,
          );
          _hasAppliedPendingFromStream = true;
        }
        if (forceRefresh) {
          // A user-requested refresh is complete only after every Firebase
          // page has been fetched and committed to the local catalog.
          if (mounted) setState(() => _refreshing = true);
          await HomeownerInspirationGalleryFeatureAccess.refreshGalleryItems(
            forceRefresh: true,
          );
          if (mounted) setState(() => _refreshing = false);
        } else {
          // Items are visible — refresh stale data in the background.
          unawaited(_backgroundStalenessRefresh(sw));
        }
        HomeownerLogger.repositoryLoadSuccess(
          feature: _feature,
          route: _route,
          operation: 'loadGalleryItems',
          traceId: HomeownerLogger.ensureTraceId('gallery'),
          durationMs: sw.elapsedMilliseconds,
          fields: <String, Object?>{
            'source': forceRefresh
                ? 'network_complete_refresh'
                : 'local_cache_fast',
            'itemCount': _items.length,
            'forceRefresh': forceRefresh,
          },
        );
        return;
      }

      // Truly empty cache: must wait for network to get anything to show.
      if (mounted) setState(() => _refreshing = true);
      await HomeownerInspirationGalleryFeatureAccess.refreshGalleryItems(
        forceRefresh: forceRefresh,
      );
      if (mounted) setState(() => _refreshing = false);
      HomeownerLogger.repositoryLoadSuccess(
        feature: _feature,
        route: _route,
        operation: 'loadGalleryItems',
        traceId: HomeownerLogger.ensureTraceId('gallery'),
        durationMs: sw.elapsedMilliseconds,
        fields: <String, Object?>{
          'source': 'network_cold_start',
          'itemCount': _items.length,
          'forceRefresh': forceRefresh,
        },
      );
    } catch (e, st) {
      HomeownerLogger.repositoryLoadError(
        feature: _feature,
        route: _route,
        operation: 'loadGalleryItems',
        traceId: HomeownerLogger.ensureTraceId('gallery'),
        durationMs: sw.elapsedMilliseconds,
        error: e,
        stackTrace: st,
        fields: <String, Object?>{
          'forceRefresh': forceRefresh,
          'isArchitectureGalleryRoute': _isArchitectureGalleryRoute,
        },
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        if (_items.isNotEmpty) {
          _error = 'Some designs could not be loaded. Pull down to retry.';
        } else if (isInspirationGalleryFailedPrecondition(e)) {
          _error =
              'Search index is still building. Try again in a few minutes, or ask your admin to deploy Firestore indexes.';
        } else if (isInspirationGalleryAccessDenied(e)) {
          _error = 'You do not have access to the inspiration gallery.';
        } else {
          _error = 'Failed to load inspiration gallery.';
        }
      });
      await reportInspirationGalleryLoadError(
        e,
        st,
        forceRefresh: forceRefresh,
      );
    }
  }

  /// Checks staleness and triggers a full refresh entirely off the critical
  /// path. The stream subscription pushes the updated rows into the UI once
  /// the SQLite write completes, so nothing here needs to call setState.
  Future<void> _backgroundStalenessRefresh(Stopwatch sw) async {
    try {
      final stale =
          await HomeownerInspirationGalleryFeatureAccess.isCacheStale();
      if (!stale || !mounted) return;
      if (mounted) {
        setState(() {
          _refreshing = true;
          _error = '';
        });
      }
      await HomeownerInspirationGalleryFeatureAccess.refreshGalleryItems();
      HomeownerLogger.repositoryLoadSuccess(
        feature: _feature,
        route: _route,
        operation: 'loadGalleryItems_backgroundRefresh',
        traceId: HomeownerLogger.ensureTraceId('gallery'),
        durationMs: sw.elapsedMilliseconds,
        fields: <String, Object?>{'source': 'background_stale_refresh'},
      );
    } catch (e, st) {
      HomeownerLogger.repositoryLoadError(
        feature: _feature,
        route: _route,
        operation: 'loadGalleryItems_backgroundRefresh',
        traceId: HomeownerLogger.ensureTraceId('gallery'),
        durationMs: sw.elapsedMilliseconds,
        error: e,
        stackTrace: st,
        fields: <String, Object?>{'source': 'background_stale_refresh'},
      );
      if (mounted) {
        setState(() {
          _error = 'Some designs could not be loaded. Pull down to retry.';
        });
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _refreshGalleryItems() => _loadGalleryItems(forceRefresh: true);

  @override
  void dispose() {
    _gridScrollController.removeListener(_onGridScroll);
    _gridScrollController.dispose();
    _gallerySubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterSheet(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var tempCatId = _filterCategoryId;
    var tempSubCatId = _filterSubCategoryId;
    final tempTags = Set<String>.from(_filterSelectedTags);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final categories = _categoryOptions;
          final subCategories = _subCategoryOptionsFor(tempCatId);
          final tags = InspirationFilterTaxonomy.tagsFor(
            tempCatId,
            tempSubCatId,
          );
          return DraggableScrollableSheet(
            initialChildSize: 0.62,
            minChildSize: 0.4,
            maxChildSize: 0.92,
            expand: false,
            builder: (ctx, scrollCtrl) => Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBackground : Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(data.sr(20)),
                ),
              ),
              child: Column(
                children: [
                  // Drag handle
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: data.sy(10)),
                    child: Container(
                      width: data.sx(40),
                      height: data.sy(4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Header row
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(20),
                      vertical: data.sy(4),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Filters',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: data.sp(18).clamp(16.0, 18.0),
                            color: isDark
                                ? AppColors.darkText
                                : const Color(0xFF111827),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setSheet(() {
                            tempCatId = '';
                            tempSubCatId = '';
                            tempTags.clear();
                          }),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF4E8F70),
                            padding: EdgeInsets.zero,
                          ),
                          child: Text(
                            'Clear All',
                            style: TextStyle(
                              fontSize: data.sp(13).clamp(11.0, 13.0),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFE5E7EB),
                  ),
                  // Scrollable sections
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      padding: EdgeInsets.fromLTRB(
                        data.sx(20),
                        data.sy(16),
                        data.sx(20),
                        data.sy(8),
                      ),
                      children: [
                        if (categories.isNotEmpty) ...[
                          _filterLabel('Main Category', data),
                          SizedBox(height: data.sy(10)),
                          Wrap(
                            spacing: data.sx(8),
                            runSpacing: data.sy(8),
                            children: categories.map((cat) {
                              final sel = tempCatId == cat.id;
                              return _filterChip(
                                label: cat.label,
                                selected: sel,
                                data: data,
                                onTap: () => setSheet(() {
                                  tempCatId = sel ? '' : cat.id;
                                  tempSubCatId = '';
                                  tempTags.clear();
                                }),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: data.sy(20)),
                        ],
                        if (subCategories.isNotEmpty) ...[
                          _filterLabel('Subcategory', data),
                          SizedBox(height: data.sy(10)),
                          Wrap(
                            spacing: data.sx(8),
                            runSpacing: data.sy(8),
                            children: subCategories.map((sub) {
                              final sel = tempSubCatId == sub.id;
                              return _filterChip(
                                label: sub.label,
                                selected: sel,
                                data: data,
                                onTap: () => setSheet(() {
                                  tempSubCatId = sel ? '' : sub.id;
                                  tempTags.clear();
                                }),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: data.sy(20)),
                        ],
                        if (tags.isNotEmpty) ...[
                          _filterLabel('Tags', data),
                          SizedBox(height: data.sy(10)),
                          Wrap(
                            spacing: data.sx(8),
                            runSpacing: data.sy(8),
                            children: tags.map((tag) {
                              final selected = tempTags.contains(tag);
                              return _filterChip(
                                label: tag,
                                selected: selected,
                                data: data,
                                onTap: () => setSheet(() {
                                  if (!tempTags.add(tag)) tempTags.remove(tag);
                                }),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: data.sy(20)),
                        ],
                        if (categories.isEmpty && subCategories.isEmpty)
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: data.sy(32),
                            ),
                            child: Center(
                              child: Text(
                                'No filters available yet.\nUpload images from the admin panel first.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.darkMutedText
                                      : const Color(0xFF9CA3AF),
                                  fontSize: data.sp(13).clamp(11.0, 13.0),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Apply button
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(20),
                      data.sy(8),
                      data.sx(20),
                      data.sy(28),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _filterCategoryId = tempCatId;
                            _filterSubCategoryId = tempSubCatId;
                            _filterSelectedTags
                              ..clear()
                              ..addAll(tempTags);
                            if (_activeFilter != 'All' &&
                                !_filters.contains(_activeFilter)) {
                              _activeFilter = 'All';
                            }
                          });
                          Navigator.of(ctx).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4E8F70),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: data.sy(14)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(data.sr(12)),
                          ),
                        ),
                        child: Text(
                          'Apply Filters',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: data.sp(15).clamp(13.0, 15.0),
                          ),
                        ),
                      ),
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

  Widget _filterLabel(String text, ResponsivePageData data) => Padding(
    padding: EdgeInsets.only(bottom: data.sy(2)),
    child: Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: data.sp(14).clamp(12.0, 14.0),
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkText
            : const Color(0xFF374151),
      ),
    ),
  );

  Widget _filterChip({
    required String label,
    required bool selected,
    required ResponsivePageData data,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(data.sr(20)),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(14),
        vertical: data.sy(7),
      ),
      decoration: BoxDecoration(
        color: selected
            ? const Color(0xFF4E8F70)
            : (Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkSurface
                  : Colors.white),
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(
          color: selected
              ? const Color(0xFF4E8F70)
              : (Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkBorder
                    : const Color(0xFFD1D5DB)),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected
              ? Colors.white
              : (Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF374151)),
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          fontSize: data.sp(13).clamp(11.0, 13.0),
        ),
      ),
    ),
  );

  void _onTapGalleryItem(_GalleryItemData item) {
    final args = RouteArgs.fromContext(context);
    final windowEstimates = args['windowEstimates'];
    final routeFlowKind = RouteArgs.string(args, 'flowKind');
    final itemPromotedCategoryId = _promotedCategoryId(
      item.categoryId,
      item.subCategoryId,
    );
    final selectedCategoryId = _filterCategoryId.trim().isNotEmpty
        ? _filterCategoryId.trim()
        : itemPromotedCategoryId;
    final flowKind =
        routeFlowKind ??
        _defaultFlowKindForPromotedCategory(selectedCategoryId);
    final routeFlowLabel = RouteArgs.string(args, 'flowLabel') ?? '';
    final flowLabel = routeFlowLabel.trim().isNotEmpty
        ? routeFlowLabel
        : _defaultFlowLabelForPromotedCategory(selectedCategoryId);
    final spaceRoomId = RouteArgs.string(args, 'spaceRoomId') ?? '';
    final exteriorPlotId = RouteArgs.string(args, 'exteriorPlotId') ?? '';
    final ceilingRoomIdArg = RouteArgs.string(args, 'ceilingRoomId') ?? '';
    final wardrobeSubCategoryId =
        RouteArgs.string(args, 'wardrobeSubCategoryId') ?? '';
    final isSafetyGrillsFlow = flowKind == 'safetyGrills';
    final isMainGateFlow = flowKind == 'mainGate';
    final isEntranceDoorFlow = flowKind == 'entranceDoor';
    final isRoomDoorFlow = flowKind == 'roomDoor';
    final isCeilingsFlow = flowKind == 'ceilings';
    final materialType =
        RouteArgs.string(args, 'materialType') ??
        (flowKind == 'windowEstimate' ? 'Aluminum' : '');
    final windowTypeIdArg = RouteArgs.string(args, 'windowTypeId') ?? '';
    final windowPanelCountArg =
        RouteArgs.intValue(args, 'windowPanelCount') ?? 0;
    final galleryFirstToMeasurements =
        RouteArgs.boolValue(args, 'galleryFirstToMeasurements') ??
        (flowKind == 'windowEstimate' && windowEstimates == null);
    final homeownerEstimateName = RouteArgs.string(args, 'estimateName');
    final homeownerFolderIconId =
        EstimateFolderIcons.resolvedIdFromArgumentsMap(args);
    final boardEstimateMode =
        RouteArgs.boolValue(args, 'boardEstimateMode') ?? false;
    final boardEstimateId = RouteArgs.string(args, 'boardEstimateId');
    final selectedWindowIndexForGallery =
        RouteArgs.intValue(args, 'selectedWindowIndex') ?? 0;
    final isAluminumPanelFlow = flowKind == 'aluminumPanel';
    final hideProductActions =
        (flowKind == null &&
            windowEstimates == null &&
            wardrobeSubCategoryId.isEmpty &&
            spaceRoomId.isEmpty &&
            exteriorPlotId.isEmpty &&
            ceilingRoomIdArg.isEmpty &&
            flowLabel.isEmpty) ||
        flowKind == 'kitchenWardrobe' ||
        flowKind == 'clothingWardrobe' ||
        flowKind == 'spaceDesigner';

    AppRouter.push(
      context,
      AppRouter.homeOwnerInspirationProductDetails,
      arguments: {
        'designId': item.id,
        'productId': item.productId,
        'title': item.title,
        'previewImageUrl': item.imageUrl,
        'fallbackImageUrl': item.fallbackImageUrl,
        'galleryImageUrls': item.galleryImageUrls,
        'arModelUrl': item.arModelUrl,
        'architectureImageKinds': item.architectureImageKinds,
        'architectureLayoutLocked': item.architectureLayoutLocked,
        'sourcePayload': item.sourcePayload,
        'description': item.description,
        'descriptionHtml': item.descriptionHtml,
        'displayTags': item.displayTags,
        'technicalTags': item.allTags,
        'windowEstimates': windowEstimates,
        'materialType': materialType,
        'isSafetyGrillsFlow': isSafetyGrillsFlow,
        'isMainGateFlow': isMainGateFlow,
        'isEntranceDoorFlow': isEntranceDoorFlow,
        'isRoomDoorFlow': isRoomDoorFlow,
        'isCeilingsFlow': isCeilingsFlow,
        'flowKind': flowKind,
        'flowLabel': flowLabel,
        'railingsGrillsLine':
            RouteArgs.string(args, 'railingsGrillsLine') ??
            (selectedCategoryId == 'railings' ||
                    selectedCategoryId == 'safety_grills'
                ? selectedCategoryId
                : null),
        'spaceRoomId': spaceRoomId,
        'exteriorPlotId': exteriorPlotId,
        'ceilingRoomId': ceilingRoomIdArg,
        'wardrobeSubCategoryId': wardrobeSubCategoryId,
        'windowTypeId': windowTypeIdArg,
        'windowPanelCount': windowPanelCountArg,
        'galleryFirstToMeasurements': galleryFirstToMeasurements,
        'hideProductActions': hideProductActions,
        if (homeownerEstimateName != null &&
            homeownerEstimateName.trim().isNotEmpty)
          'homeownerEstimateName': homeownerEstimateName.trim(),
        'folderIconId': homeownerFolderIconId,
        if (boardEstimateMode) 'boardEstimateMode': true,
        'boardEstimateId': ?boardEstimateId,
        if (_boardDesignMode) ...{
          'boardDesignMode': true,
          'boardDesignInitiallySaved': _boardSavedDesignIds.contains(item.id),
          'onBoardDesignToggle': _toggleBoardDesignFromDetails,
        },
        'selectedWindowIndex': selectedWindowIndexForGallery,
        if (isAluminumPanelFlow) ...{
          'panelCount': RouteArgs.intValue(args, 'panelCount') ?? 1,
          'selectedPanelIndex':
              RouteArgs.intValue(args, 'selectedPanelIndex') ?? 0,
          'panelDrafts': args['panelDrafts'],
          'length': RouteArgs.string(args, 'length') ?? '',
          'height': RouteArgs.string(args, 'height') ?? '',
        },
      },
    );
  }

  void _onToggleLike(_GalleryItemData item) {
    if (_boardDesignMode) {
      _toggleBoardDesignFromDetails(_boardDesignPayload(item));
      return;
    }
    if (!LocalStorageService.instance.isLoggedIn) {
      HomeownerLogger.info('gallery_wishlist_blocked_guest', {
        'feature': _feature,
        'route': _route,
        'designId': item.id,
      });
      AppRouter.go(context, HomeownerShellRouteNames.profile);
      return;
    }
    setState(() {
      HomeownerInspirationFeatureAccess.toggleWishlist(
        designId: item.id,
        title: item.title,
        previewImageUrl: (item.imageUrl ?? '').trim(),
        productId: item.productId.trim().isEmpty ? null : item.productId.trim(),
      );
    });
  }

  void _toggleBoardDesignFromDetails(Map<String, dynamic> payload) {
    final designId = payload['designId']?.toString() ?? '';
    if (designId.isEmpty) return;
    setState(() {
      if (!_boardSavedDesignIds.add(designId)) {
        _boardSavedDesignIds.remove(designId);
      }
    });
    _onBoardDesignToggle?.call(payload);
  }

  Map<String, dynamic> _boardDesignPayload(_GalleryItemData item) {
    final args = RouteArgs.fromContext(context);
    final flowKind = RouteArgs.string(args, 'flowKind');
    final flowLabel = RouteArgs.string(args, 'flowLabel');
    final railingsGrillsLine = RouteArgs.string(args, 'railingsGrillsLine');
    final routeArguments = <String, dynamic>{
      'designId': item.id,
      'productId': item.productId,
      'title': item.title,
      'previewImageUrl': item.imageUrl,
      'fallbackImageUrl': item.fallbackImageUrl,
      'galleryImageUrls': item.galleryImageUrls,
      'arModelUrl': item.arModelUrl,
      'architectureImageKinds': item.architectureImageKinds,
      'architectureLayoutLocked': item.architectureLayoutLocked,
      'description': item.description,
      'descriptionHtml': item.descriptionHtml,
      'displayTags': item.displayTags,
      'technicalTags': item.allTags,
      'flowKind': ?flowKind,
      'flowLabel': ?flowLabel,
      'railingsGrillsLine': ?railingsGrillsLine,
      'hideProductActions': false,
    };
    return <String, dynamic>{
      'designId': item.id,
      'title': item.title,
      'previewImageUrl': (item.imageUrl ?? '').trim(),
      if (item.productId.trim().isNotEmpty) 'productId': item.productId.trim(),
      'routeArguments': routeArguments,
    };
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final windowEstimates = args['windowEstimates'];
    final flowKind = RouteArgs.string(args, 'flowKind');
    final flowLabel = RouteArgs.string(args, 'flowLabel') ?? '';
    final spaceRoomId = RouteArgs.string(args, 'spaceRoomId') ?? '';
    final exteriorPlotId = RouteArgs.string(args, 'exteriorPlotId') ?? '';
    final ceilingRoomIdArg = RouteArgs.string(args, 'ceilingRoomId') ?? '';
    final wardrobeSubCategoryId =
        RouteArgs.string(args, 'wardrobeSubCategoryId') ?? '';
    final isSafetyGrillsFlow = flowKind == 'safetyGrills';
    final doorsGateSubCategoryId = _doorsGateSubCategoryForRoute(flowKind);

    final isSpaceDesignerFlow = flowKind == 'spaceDesigner';
    final isExteriorPlotFlow = flowKind == 'exteriorPlot';
    final isExteriorPlotAllFlow = flowKind == 'exteriorPlotAll';
    final isCeilingsFlow = flowKind == 'ceilings';
    final isWardrobeFlow =
        flowKind == 'kitchenWardrobe' || flowKind == 'clothingWardrobe';
    final isWindowEstimateFlow =
        flowKind == 'windowEstimate' ||
        (flowKind == null && windowEstimates != null);
    final isAluminumPanelFlow = flowKind == 'aluminumPanel';
    final query = _searchController.text.trim().toLowerCase();

    final baseItems =
        isCeilingsFlow && (flowLabel.isNotEmpty || ceilingRoomIdArg.isNotEmpty)
        ? _items
              .where(
                (item) =>
                    _matchesCeilingSelection(item, flowLabel, ceilingRoomIdArg),
              )
              .toList()
        : isSpaceDesignerFlow &&
              (flowLabel.isNotEmpty || spaceRoomId.isNotEmpty)
        ? _items
              .where(
                (item) => _matchesSpaceSelection(item, flowLabel, spaceRoomId),
              )
              .toList()
        : isExteriorPlotAllFlow
        ? _items.where(_matchesAnyExteriorPlotItem).toList()
        : isExteriorPlotFlow &&
              (flowLabel.isNotEmpty || exteriorPlotId.isNotEmpty)
        ? _items
              .where(
                (item) => _matchesExteriorPlotSelection(
                  item,
                  flowLabel,
                  exteriorPlotId,
                ),
              )
              .toList()
        : isWardrobeFlow &&
              (flowLabel.isNotEmpty || wardrobeSubCategoryId.isNotEmpty)
        ? _items
              .where(
                (item) => _matchesWardrobeSelection(
                  item,
                  flowKind ?? '',
                  flowLabel,
                  wardrobeSubCategoryId,
                ),
              )
              .toList()
        : isSafetyGrillsFlow
        ? _items.where((item) => _matchesRailingsGrillsItem(item)).toList()
        : doorsGateSubCategoryId != null
        ? _items
              .where(
                (item) =>
                    _matchesDoorsGateSubCategory(item, doorsGateSubCategoryId),
              )
              .toList()
        : isWindowEstimateFlow
        ? _windowEstimateDisplayPool(_items)
        : isAluminumPanelFlow
        ? _items
              .where(
                (item) =>
                    _matchesAluminumPanelSelection(item, wardrobeSubCategoryId),
              )
              .toList()
        : _isArchitectureGalleryRoute
        ? _items
        : _items.where((item) => !_isArchitectureGalleryItem(item)).toList();

    final advancedItems = _activeFilterCount == 0
        ? baseItems
        : baseItems.where((item) {
            if (_filterCategoryId.isNotEmpty) {
              final catOk = _matchesPromotedCategory(item, _filterCategoryId);
              if (!catOk) return false;
            }
            if (_filterSubCategoryId.isNotEmpty &&
                !_matchesFilterSubcategory(item, _filterSubCategoryId)) {
              return false;
            }
            if (_filterSelectedTags.isNotEmpty &&
                !_filterSelectedTags.any(
                  (chip) =>
                      item.allTags.any(
                        (at) => _filterChipMatchesTag(at, chip),
                      ) ||
                      _filterChipMatchesTag(item.tag, chip),
                )) {
              return false;
            }
            return true;
          }).toList();

    final filteredItems = advancedItems.where((item) {
      final filter = _activeFilter;
      final matchesFilter =
          filter == 'All' ||
          _filterChipMatchesTag(item.tag, filter) ||
          item.allTags.any((t) => _filterChipMatchesTag(t, filter));
      final matchesSearch =
          query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.subCategory.toLowerCase().contains(query) ||
          item.tag.toLowerCase().contains(query) ||
          item.allTags.any((t) => t.toLowerCase().contains(query));
      return matchesFilter && matchesSearch;
    }).toList();

    final nextPaginationSignature = <Object>[
      query,
      _activeFilter,
      _filterCategoryId,
      _filterSubCategoryId,
      _filterSelectedTags.toList()..sort(),
      flowKind ?? '',
    ].join('|');
    final paginationChanged = nextPaginationSignature != _paginationSignature;
    final effectiveVisibleLimit = paginationChanged
        ? _galleryPageSize
        : _visibleItemLimit;
    final visibleItems = filteredItems
        .take(effectiveVisibleLimit)
        .toList(growable: false);
    _currentFilteredTotal = filteredItems.length;
    if (paginationChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _paginationSignature == nextPaginationSignature) return;
        setState(() {
          _paginationSignature = nextPaginationSignature;
          _visibleItemLimit = _galleryPageSize;
          _loadingMore = false;
        });
      });
    }

    final galleryShowsEmptyPlaceholder =
        !_loading && !_refreshing && filteredItems.isEmpty && _error.isEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const darkHeaderBackground = Color(0xFF000000);
    final pageBackground = isDark
        ? AppColors.darkBackground
        : const Color(0xFFF0F5F3);

    return ResponsivePage(
      designWidth: HomeOwnerInspirationGalleryPage._designWidth,
      designHeight: HomeOwnerInspirationGalleryPage._designHeight,
      backgroundColor: pageBackground,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        final scrollNavPad = HomeOwnerStackedNavLayout.scrollBottomOnly(
          context,
          data,
        );
        return ListenableBuilder(
          listenable: DesignWishlist.instance.savedDesignsListenable,
          builder: (context, _) {
            return Stack(
              fit: StackFit.expand,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ColoredBox(
                      color: isDark
                          ? darkHeaderBackground
                          : const Color(0xFFF0F5F3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(height: data.sy(59)),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: homeOwnerTabletInset(data),
                            ),
                            child: _buildHeader(context, data),
                          ),
                          SizedBox(height: data.sy(12)),
                          if (_isArchitectureGalleryRoute)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                data.sx(12),
                                0,
                                data.sx(12),
                                data.sy(12),
                              ),
                              child: const PlanYourLayoutButton(),
                            ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: data.sx(8),
                            ),
                            child: _buildSearchBar(context, data),
                          ),
                          if (_error.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: data.sx(12),
                                vertical: data.sy(4),
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _error,
                                  style: TextStyle(
                                    color: const Color(0xFFB91C1C),
                                    fontSize: data.sp(12).clamp(10.0, 12.0),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),

                          // if (displayFilters.isNotEmpty ||
                          //     _activeFilterCount > 0) ...[
                          //   SizedBox(height: data.sy(4)),
                          //   Builder(
                          //     builder: (ctx) {
                          //       final appliedSet = _appliedAdvancedFilters
                          //           .map((l) => l.toLowerCase())
                          //           .toSet();

                          //       final seen = <String>{};
                          //       final ordered =
                          //           <({String label, bool selected})>[];

                          //       for (final applied in _appliedAdvancedFilters) {
                          //         final key = applied.toLowerCase();
                          //         if (seen.contains(key)) continue;
                          //         seen.add(key);
                          //         final canonical = displayFilters.firstWhere(
                          //           (f) => f.toLowerCase() == key,
                          //           orElse: () => applied,
                          //         );
                          //         ordered.add((
                          //           label: canonical,
                          //           selected: true,
                          //         ));
                          //       }

                          //       if (_activeFilter != 'All' &&
                          //           isInspirationUserVisibleTag(
                          //             _activeFilter,
                          //           ) &&
                          //           !seen.contains(
                          //             _activeFilter.toLowerCase(),
                          //           )) {
                          //         seen.add(_activeFilter.toLowerCase());
                          //         ordered.add((
                          //           label: _activeFilter,
                          //           selected: true,
                          //         ));
                          //       }

                          //       for (final filter in displayFilters) {
                          //         if (!isInspirationUserVisibleTag(filter)) {
                          //           continue;
                          //         }
                          //         final key = filter.toLowerCase();
                          //         if (seen.contains(key)) continue;
                          //         seen.add(key);
                          //         ordered.add((label: filter, selected: false));
                          //       }

                          //       Widget chip({
                          //         required String label,
                          //         required bool selected,
                          //         required VoidCallback onTap,
                          //       }) {
                          //         final isDark =
                          //             Theme.of(context).brightness ==
                          //             Brightness.dark;
                          //         return Padding(
                          //           padding: EdgeInsets.only(right: data.sx(8)),
                          //           child: InkWell(
                          //             onTap: onTap,
                          //             borderRadius: BorderRadius.circular(
                          //               data.sr(20),
                          //             ),
                          //             child: Container(
                          //               padding: EdgeInsets.symmetric(
                          //                 horizontal: homeOwnerTabletInset(
                          //                   data,
                          //                 ),
                          //               ),
                          //               decoration: BoxDecoration(
                          //                 gradient: selected
                          //                     ? AppColors.primaryGrGradient
                          //                     : null,
                          //                 color: selected
                          //                     ? null
                          //                     : (isDark
                          //                           ? darkHeaderSurface
                          //                           : Colors.white),
                          //                 borderRadius: BorderRadius.circular(
                          //                   data.sr(20),
                          //                 ),
                          //                 border: Border.all(
                          //                   color: selected
                          //                       ? Colors.transparent
                          //                       : (isDark
                          //                             ? AppColors.darkBorder
                          //                             : const Color(
                          //                                 0xFFE5E5E5,
                          //                               )),
                          //                 ),
                          //               ),
                          //               child: Center(
                          //                 child: Text(
                          //                   label,
                          //                   style: TextStyle(
                          //                     color: selected
                          //                         ? Colors.white
                          //                         : (isDark
                          //                               ? AppColors
                          //                                     .darkMutedText
                          //                               : const Color(
                          //                                   0xFF646464,
                          //                                 )),
                          //                     fontWeight: FontWeight.w500,
                          //                     fontSize: data
                          //                         .sp(13)
                          //                         .clamp(11.0, 13.0),
                          //                   ),
                          //                 ),
                          //               ),
                          //             ),
                          //           ),
                          //         );
                          //       }

                          //       return SizedBox(
                          //         height: data.sy(38).clamp(34.0, 42.0),
                          //         child: ListView(
                          //           scrollDirection: Axis.horizontal,
                          //           physics: const ClampingScrollPhysics(),
                          //           padding: EdgeInsets.symmetric(
                          //             horizontal: data.sx(8),
                          //           ),
                          //           children: ordered.map((entry) {
                          //             final isApplied = appliedSet.contains(
                          //               entry.label.toLowerCase(),
                          //             );
                          //             final isActive =
                          //                 entry.label == _activeFilter;
                          //             return chip(
                          //               label: entry.label,
                          //               selected: entry.selected,
                          //               onTap: () {
                          //                 if (isApplied) {
                          //                   _removeAdvancedFilter(entry.label);
                          //                 } else {
                          //                   setState(
                          //                     () => _activeFilter = isActive
                          //                         ? 'All'
                          //                         : entry.label,
                          //                   );
                          //                 }
                          //               },
                          //             );
                          //           }).toList(),
                          //         ),
                          //       );
                          //     },
                          //   ),
                          // ],
                          SizedBox(height: data.sy(6)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ClipRect(
                        child: galleryShowsEmptyPlaceholder
                            ? RefreshIndicator(
                                onRefresh: _refreshGalleryItems,
                                child: ListView(
                                  physics: const AlwaysScrollableScrollPhysics(
                                    parent: ClampingScrollPhysics(),
                                  ),
                                  padding: scrollNavPad.add(
                                    EdgeInsets.symmetric(
                                      horizontal: data.sx(24),
                                    ),
                                  ),
                                  children: [
                                    SizedBox(height: data.height * 0.18),
                                    Icon(
                                      Icons.image_search_rounded,
                                      size: data.sr(52).clamp(44.0, 56.0),
                                      color: const Color(0xFFD1D5DB),
                                    ),
                                    SizedBox(height: data.sy(14)),
                                    Text(
                                      'No designs found',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: data.sp(16).clamp(14.0, 16.0),
                                        color: const Color(0xFF6B7280),
                                      ),
                                    ),
                                    SizedBox(height: data.sy(6)),
                                    Text(
                                      'Images matching your selection will\nappear here once uploaded.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: data.sp(13).clamp(11.0, 13.0),
                                        color: const Color(0xFF9CA3AF),
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final gridColumns =
                                      constraints.maxWidth >= 1180
                                      ? 4
                                      : constraints.maxWidth >= 760
                                      ? 3
                                      : 2;
                                  final horizontalGridPadding = data.sx(8);
                                  final crossAxisSpacing = data.sx(12);
                                  final tileWidth =
                                      (constraints.maxWidth -
                                          (horizontalGridPadding * 2) -
                                          (crossAxisSpacing *
                                              (gridColumns - 1))) /
                                      gridColumns;
                                  return Stack(
                                    children: [
                                      RefreshIndicator(
                                        onRefresh: _refreshGalleryItems,
                                        child: MasonryGridView.builder(
                                          controller: _gridScrollController,
                                          physics:
                                              const AlwaysScrollableScrollPhysics(
                                                parent: ClampingScrollPhysics(),
                                              ),
                                          cacheExtent: constraints.maxHeight,
                                          padding: scrollNavPad.add(
                                            EdgeInsets.only(
                                              bottom: data.sy(54),
                                              left: horizontalGridPadding,
                                              right: horizontalGridPadding,
                                            ),
                                          ),
                                          gridDelegate:
                                              SliverSimpleGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: gridColumns,
                                              ),
                                          mainAxisSpacing: data.sy(12),
                                          crossAxisSpacing: crossAxisSpacing,
                                          itemCount: visibleItems.length,
                                          itemBuilder: (context, index) {
                                            final item = visibleItems[index];
                                            return RepaintBoundary(
                                              child: _GalleryCard(
                                                key: ValueKey(item.id),
                                                data: data,
                                                item: item,
                                                tileWidth: tileWidth,
                                                isLiked: _boardDesignMode
                                                    ? _boardSavedDesignIds
                                                          .contains(item.id)
                                                    : DesignWishlist.instance
                                                          .isSaved(item.id),
                                                onTap: () =>
                                                    _onTapGalleryItem(item),
                                                onToggleLike: () =>
                                                    _onToggleLike(item),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      if (_loadingMore)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom:
                                              scrollNavPad.bottom + data.sy(8),
                                          child: IgnorePointer(
                                            child: Center(
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .surface
                                                      .withValues(alpha: 0.94),
                                                  borderRadius:
                                                      BorderRadius.circular(18),
                                                ),
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 7,
                                                      ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      if (_loadingMore) ...[
                                                        const SizedBox.square(
                                                          dimension: 14,
                                                          child:
                                                              CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                      ],
                                                      if (_loadingMore)
                                                        Text(
                                                          'Loading more designs…',
                                                          style:
                                                              Theme.of(context)
                                                                  .textTheme
                                                                  .labelMedium,
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
                // Full-screen centered loading overlay
                if (_loading && _items.isEmpty)
                  Positioned.fill(
                    child: ColoredBox(
                      color: pageBackground.withValues(
                        alpha: isDark ? 0.84 : 0.7,
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF4E8F70),
                          strokeWidth: 2.5,
                        ),
                      ),
                    ),
                  ),
                if (_refreshing && _items.isNotEmpty)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: const LinearProgressIndicator(
                      minHeight: 2,
                      color: Color(0xFF4E8F70),
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: HomeOwnerBottomNav(
                    data: data,
                    activeTab: HomeOwnerNavTab.home,
                    disableActiveState: true,
                    useViewPaddingBottomInset: true,
                    onTabSelected: (i) =>
                        HomeOwnerBottomNav.navigateToDashboardTab(context, i),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'Inspiration Gallery',
      foregroundColor: isDark ? AppColors.darkText : Colors.black,
      onBack: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }
        final target = _routeExitRouteName.isNotEmpty
            ? _routeExitRouteName
            : _routeFlowKind == 'exteriorPlot' ||
                  _routeFlowKind == 'exteriorPlotAll'
            ? AppRouter.homeOwnerExteriorPlotSizes
            : _routeFlowKind == 'spaceDesigner'
            ? AppRouter.homeOwnerSpaceDesigner
            : AppRouter.homeOwnerInterface;
        AppRouter.go(context, target);
      },
    );
  }

  Widget _buildSearchBar(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const darkHeaderSurface = Color(0xFF3C3C3C);
    return Container(
      height: data.sy(49).clamp(46.0, 52.0),
      decoration: BoxDecoration(
        color: isDark ? darkHeaderSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(41)),
        border: Border.all(
          color: isDark ? Colors.transparent : const Color(0xFFD7D7D7),
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            color: isDark ? AppColors.darkMutedText : const Color(0xFF9CA3AF),
            size: data.sr(18),
          ),
          SizedBox(width: data.sx(6)),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                filled: false,
                fillColor: Colors.transparent,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: 'Search Designs...',
                hintStyle: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF9CA3AF),
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w400,
                ),
                isDense: true,
              ),
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF3E3E3E),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          // Filter icon — gradient tint + dot badge when filters are active
          InkWell(
            onTap: () => _showFilterSheet(context, data),
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Padding(
              padding: EdgeInsets.all(data.sr(4)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Icon: gradient tint when active, grey when idle
                  _activeFilterCount > 0
                      ? ShaderMask(
                          shaderCallback: (bounds) =>
                              AppColors.primaryGrGradient.createShader(bounds),
                          blendMode: BlendMode.srcIn,
                          child: Icon(
                            Icons.tune_rounded,
                            color: Colors.white,
                            size: data.sr(20),
                          ),
                        )
                      : Icon(
                          Icons.tune_rounded,
                          color: isDark
                              ? AppColors.darkText
                              : const Color(0xFF8C95A3),
                          size: data.sr(20),
                        ),
                  // Small gradient dot above the icon when filters are on
                  if (_activeFilterCount > 0)
                    Positioned(
                      top: -5,
                      right: -3,
                      child: Container(
                        width: data.sr(9),
                        height: data.sr(9),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGrGradient,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryCard extends StatefulWidget {
  const _GalleryCard({
    super.key,
    required this.data,
    required this.item,
    required this.tileWidth,
    required this.isLiked,
    required this.onTap,
    required this.onToggleLike,
  });

  final ResponsivePageData data;
  final _GalleryItemData item;
  final double tileWidth;
  final bool isLiked;
  final VoidCallback onTap;
  final VoidCallback onToggleLike;

  @override
  State<_GalleryCard> createState() => _GalleryCardState();
}

class _GalleryCardState extends State<_GalleryCard> {
  late double _aspectRatio;

  @override
  void initState() {
    super.initState();
    _aspectRatio = _safeInitialAspectRatio(widget.item.initialAspectRatio);
    unawaited(_resolveAspectRatio());
  }

  @override
  void didUpdateWidget(covariant _GalleryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id == widget.item.id &&
        oldWidget.item.imageUrl == widget.item.imageUrl &&
        oldWidget.item.fallbackImageUrl == widget.item.fallbackImageUrl &&
        oldWidget.item.galleryImageUrls == widget.item.galleryImageUrls) {
      return;
    }
    _aspectRatio = _safeInitialAspectRatio(widget.item.initialAspectRatio);
    unawaited(_resolveAspectRatio());
  }

  Future<void> _resolveAspectRatio() async {
    final imageUri = _preferredImageUri;
    if (imageUri.isEmpty) return;
    final itemId = widget.item.id;
    final resolved = await resolveFirestorePreviewAspectRatio(
      imageUri,
      fallbackUri: widget.item.fallbackImageUrl,
    );
    if (!mounted || widget.item.id != itemId) return;
    final ratio = _safeInitialAspectRatio(resolved);
    if ((_aspectRatio - ratio).abs() < 0.001) return;
    setState(() => _aspectRatio = ratio);
  }

  static double _safeInitialAspectRatio(double ratio) {
    if (!ratio.isFinite || ratio <= 0) {
      return inspirationSquarePreviewAspectRatio;
    }
    return ratio.clamp(0.05, 20.0);
  }

  String get _preferredImageUri {
    final thumbnail = (widget.item.imageUrl ?? '').trim();
    if (thumbnail.isNotEmpty) return thumbnail;
    final primaryGalleryUri = widget.item.galleryImageUrls
        .map((uri) => uri.trim())
        .firstWhere((uri) => uri.isNotEmpty, orElse: () => '');
    if (primaryGalleryUri.isNotEmpty) return primaryGalleryUri;
    final fallback = (widget.item.fallbackImageUrl ?? '').trim();
    if (fallback.isNotEmpty) return fallback;
    return (widget.item.imageUrl ?? '').trim();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final tileWidth = widget.tileWidth;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preferredImageUri = _preferredImageUri;
    final ratio = _aspectRatio;
    final memPx = (tileWidth * MediaQuery.devicePixelRatioOf(context)).round();
    final memCacheHeight = (memPx / ratio).round();

    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(data.sr(12)),
      child: AspectRatio(
        aspectRatio: ratio,
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(data.sr(12)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (preferredImageUri.isNotEmpty)
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) => FirestoreImage(
                      uri: preferredImageUri,
                      fit: BoxFit.contain,
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                      memCacheWidth: memPx,
                      memCacheHeight: memCacheHeight,
                      fallbackUri: (widget.item.fallbackImageUrl ?? '').trim(),
                      fadeInDuration: Duration.zero,
                      placeholder: ColoredBox(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                  ),
                )
              else
                ColoredBox(
                  color: isDark
                      ? AppColors.darkSurfaceElevated
                      : const Color(0xFFE5E7EB),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x0022141E), Color(0x6B22141E)],
                    stops: [0.7, 1.0],
                  ),
                ),
              ),
              Positioned(
                top: data.sy(6),
                right: data.sx(6),
                child: InkWell(
                  onTap: widget.onToggleLike,
                  child: Icon(
                    widget.isLiked
                        ? Icons.favorite
                        : Icons.favorite_border_rounded,
                    color: widget.isLiked
                        ? const Color(0xFFE74C5B)
                        : Colors.white,
                    size: data.sr(24).clamp(20.0, 24.0),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterOption {
  const _FilterOption({required this.id, required this.label});
  final String id;
  final String label;
}

class _GalleryItemData {
  const _GalleryItemData({
    required this.id,
    required this.title,
    required this.tag,
    required this.allTags,
    required this.displayTags,
    required this.description,
    this.descriptionHtml = '',
    required this.category,
    required this.categoryId,
    required this.subCategory,
    required this.subCategoryId,
    this.imageUrl,
    this.fallbackImageUrl,
    this.galleryImageUrls = const [],
    this.arModelUrl = '',
    this.architectureImageKinds = const [],
    this.architectureLayoutLocked = const [],
    this.sourcePayload = const <String, dynamic>{},
    this.productId = '',
    this.initialAspectRatio = inspirationPortraitPreviewAspectRatio,
  });

  final String id;
  final String title;
  final String tag;
  final List<String> allTags;
  final List<String> displayTags;
  final String description;
  final String descriptionHtml;
  final String? imageUrl;

  /// Full-size URL to retry with when [imageUrl] is a thumbnail that 404s.
  /// Null/empty when [imageUrl] is already the full-size image.
  final String? fallbackImageUrl;

  /// All gallery images (hero + `imageUrls` from Firestore). May be empty.
  final List<String> galleryImageUrls;
  final String arModelUrl;

  /// Architecture image kinds aligned to [galleryImageUrls].
  final List<String> architectureImageKinds;

  /// Architecture lock flags aligned to [galleryImageUrls].
  final List<bool> architectureLayoutLocked;
  final Map<String, dynamic> sourcePayload;
  final String category;
  final String categoryId;
  final String subCategory;
  final String subCategoryId;

  /// Linked `products/{id}` when mirrored from admin upload.
  final String productId;
  final double initialAspectRatio;
}

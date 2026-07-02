import 'package:go_router/go_router.dart';
import 'dart:async' show unawaited;

import 'package:app/core/utils/app_router.dart';
import 'package:app/core/fabricator/design_wishlist.dart';
import 'package:app/core/fabricator/inspiration_gallery_active_query.dart';
import 'package:app/core/fabricator/inspiration_repository.dart';
import 'package:app/core/fabricator/inspiration_user_visible_tags.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_preview_aspect_ratio.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/core/shared/presentation/widgets/firestore_image.dart';
import 'package:app/core/shared/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class FabricatorInspirationGalleryPage extends StatefulWidget {
  const FabricatorInspirationGalleryPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorInspirationGalleryPage> createState() =>
      _FabricatorInspirationGalleryPageState();
}

class _FabricatorInspirationGalleryPageState
    extends State<FabricatorInspirationGalleryPage> {
  static const _kWindowGallerySubCategoryIds = {
    'sliding_window',
    'open_hinged_window',
    'fixed_window',
  };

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

  static const _kRailingsHubCategoryId = 'railings_grills';
  static const _kLegacyRailingsHubCategoryId = 'railings_and_grills';

  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'All';
  bool _loading = true;
  String _error = '';
  List<String> _filters = const ['All'];
  List<_GalleryItemData> _items = const [];

  String _routeFlowKind = '';
  String _routeFlowLabel = '';
  String _routeSpaceRoomId = '';
  String _routeExteriorPlotId = '';
  String _routeCeilingRoomId = '';
  String _routeWardrobeSubCategoryId = '';
  String _routeRailingsGrillsLine = '';
  String _routeWindowTypeId = '';
  String _routeWindowMaterialType = '';
  int _routeWindowPanelCount = 0;
  bool _routeWindowEstimatesPresent = false;
  bool _routeArgsRead = false;

  String _filterCategoryId = '';
  String _filterSubCategoryId = '';
  final Set<String> _filterSelectedTags = {};

  int get _activeFilterCount =>
      (_filterCategoryId.isNotEmpty ? 1 : 0) +
      (_filterSubCategoryId.isNotEmpty ? 1 : 0) +
      _filterSelectedTags.length;

  List<String> get _appliedAdvancedFilters {
    String labelForCategory(String id) {
      final option = _categoryOptions.where((item) => item.id == id).toList();
      return option.isNotEmpty ? option.first.label : id;
    }

    String labelForSubCategory(String catId, String subId) {
      final options = _subCategoryOptionsFor(catId);
      final match = options.where((item) => item.id == subId).toList();
      return match.isNotEmpty ? match.first.label : subId;
    }

    final chips = <String>[];
    if (_filterCategoryId.isNotEmpty) {
      chips.add(labelForCategory(_filterCategoryId));
    }
    if (_filterSubCategoryId.isNotEmpty) {
      chips.add(labelForSubCategory(_filterCategoryId, _filterSubCategoryId));
    }
    if (_filterSelectedTags.isNotEmpty) {
      final tags = _filterSelectedTags.where(isInspirationUserVisibleTag).toList()
        ..sort();
      chips.addAll(tags);
    }
    return chips;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeArgsRead) return;
    _routeArgsRead = true;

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
    final windowEstimates = args['windowEstimates'];
    _routeWindowEstimatesPresent =
        windowEstimates is List && windowEstimates.isNotEmpty;
    _initPresetFiltersFromRoute();
    _loadGalleryItems();
  }

  void _initPresetFiltersFromRoute() {
    final materialFamily = _windowMaterialFamily(_routeWindowMaterialType);
    if (_routeFlowKind == 'windowEstimate' || _routeWindowEstimatesPresent) {
      _filterCategoryId = 'windows';
      if (materialFamily == 'aluminum') {
        _filterSelectedTags.add('Aluminum');
      } else if (materialFamily == 'upvc') {
        _filterSelectedTags.add('UPVC');
      }
    } else if (_routeFlowKind == 'safetyGrills') {
      _filterCategoryId = _kRailingsHubCategoryId;
      if (_routeRailingsGrillsLine.isNotEmpty) {
        _filterSubCategoryId = _routeRailingsGrillsLine;
      }
    } else if (_routeFlowKind == 'mainGate' ||
        _routeFlowKind == 'entranceDoor' ||
        _routeFlowKind == 'roomDoor') {
      _filterCategoryId = 'doors_gate';
      final doorsSubCategory = _doorsGateSubCategoryForRoute(_routeFlowKind);
      if (doorsSubCategory != null) {
        _filterSubCategoryId = doorsSubCategory;
      }
    } else if (_routeFlowKind == 'aluminumPanel') {
      _filterCategoryId = 'wardrobe_panels';
    } else if (_routeFlowKind == 'kitchenWardrobe' ||
        _routeFlowKind == 'clothingWardrobe') {
      _filterCategoryId = 'wardrobe_panels';
      if (_routeFlowLabel.isNotEmpty) {
        _filterSelectedTags.add(_routeFlowLabel);
      }
    } else if (_routeFlowKind == 'spaceDesigner') {
      _filterCategoryId = 'space_designer';
      if (_routeFlowLabel.isNotEmpty) {
        _filterSelectedTags.add(_routeFlowLabel);
      }
    }
  }

  List<String> _readStringList(dynamic value) {
    if (value is! List) return const <String>[];
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  bool _isVisibleToFabricator(List<String> rawTargetApps) {
    final targets = rawTargetApps
        .map((item) => item.trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toSet();
    if (targets.isEmpty) return true;
    return targets.contains('fabricator') || targets.contains('homeowner');
  }

  List<String> _collectAllTags(Map<String, dynamic> data) {
    final fromList = _readStringList(data['tags']);
    final singleTag = (data['tag'] ?? '').toString().trim();
    final category = (data['category'] ?? '').toString().trim();
    final sub = (data['subCategory'] ?? '').toString().trim();
    final merged = <String>{
      ...fromList,
      if (singleTag.isNotEmpty) singleTag,
      if (category.isNotEmpty) category,
      if (sub.isNotEmpty) sub,
    };
    final categoryId = (data['categoryId'] ?? '').toString().trim();
    final subCategoryId = (data['subCategoryId'] ?? '').toString().trim();
    final materialId = (data['materialId'] ?? '').toString().trim();
    if (materialId.isNotEmpty) {
      merged.add(materialId);
    }

    final subLower = subCategoryId.toLowerCase();
    final isKnownWindowSub = _kWindowGallerySubCategoryIds.contains(subLower);
    final isWindowsCategory =
        categoryId.toLowerCase() == 'windows' ||
        categoryId.toLowerCase() == 'window' ||
        category.toLowerCase() == 'windows' ||
        category.toLowerCase() == 'window' ||
        isKnownWindowSub;
    if (isWindowsCategory && subCategoryId.isNotEmpty) {
      merged.add('window_type:$subCategoryId');
    }
    if (categoryId == 'wardrobe_panels' && subCategoryId.isNotEmpty) {
      merged.add('wardrobe_subcat:$subCategoryId');
    }
    if (categoryId == 'ceilings' && subCategoryId.isNotEmpty) {
      merged.add('ceiling_room:$subCategoryId');
    }
    if (categoryId == 'space_designer' && subCategoryId.isNotEmpty) {
      merged.add('space_room:$subCategoryId');
    }
    return merged.toList();
  }

  String _extractPrimaryTag(Map<String, dynamic> data, List<String> allTags) {
    for (final tag in allTags) {
      if (isInspirationUserVisibleTag(tag)) return tag;
    }
    final visible = inspirationUserVisibleTags(_readStringList(data['tags']));
    if (visible.isNotEmpty) return visible.first;
    final subCategory = (data['subCategory'] ?? '').toString().trim();
    if (subCategory.isNotEmpty) return subCategory;
    final category = (data['category'] ?? '').toString().trim();
    if (category.isNotEmpty) return category;
    return 'General';
  }

  bool _matchesSpaceSelection(_GalleryItemData item, String flowLabel, String roomId) {
    if (item.categoryId.isNotEmpty && item.categoryId != 'space_designer') {
      return false;
    }
    if (flowLabel.isNotEmpty) {
      final lower = flowLabel.toLowerCase();
      if (item.allTags.any((tag) => tag.toLowerCase() == lower)) return true;
    }
    if (roomId.isNotEmpty) {
      final needle = 'space_room:$roomId'.toLowerCase();
      if (item.allTags.any((tag) => tag.toLowerCase() == needle)) return true;
      if (item.subCategoryId == roomId) return true;
    }
    return false;
  }

  bool _matchesDoorsGateSubCategory(_GalleryItemData item, String subCategoryId) {
    return item.categoryId == 'doors_gate' &&
        item.subCategoryId == subCategoryId;
  }

  bool _matchesWardrobeSelection(
    _GalleryItemData item,
    String flowKind,
    String flowLabel,
    String wardrobeSubCategoryId,
  ) {
    if (flowLabel.isNotEmpty) {
      final lower = flowLabel.toLowerCase();
      if (item.allTags.any((tag) => tag.toLowerCase() == lower)) return true;
    }
    if (wardrobeSubCategoryId.isNotEmpty) {
      final needle = 'wardrobe_subcat:$wardrobeSubCategoryId'.toLowerCase();
      if (item.allTags.any((tag) => tag.toLowerCase() == needle)) return true;
    }
    if (flowKind == 'kitchenWardrobe' || flowKind == 'clothingWardrobe') {
      final flowNeedle = 'wardrobe_flow:$flowKind'.toLowerCase();
      if (item.allTags.any((tag) => tag.toLowerCase() == flowNeedle)) {
        return true;
      }
    }
    return false;
  }

  bool _matchesAluminumPanelSelection(
    _GalleryItemData item,
    String wardrobeSubCategoryId,
  ) {
    final id = wardrobeSubCategoryId.trim().isEmpty
        ? 'aluminum_panel'
        : wardrobeSubCategoryId.trim();
    final needle = 'wardrobe_subcat:$id'.toLowerCase();
    return item.allTags.any((tag) => tag.toLowerCase() == needle);
  }

  bool _matchesRailingsGrillsLine(_GalleryItemData item) {
    final line = _routeRailingsGrillsLine.trim().toLowerCase();
    if (line.isEmpty) return true;
    if (item.subCategoryId.trim().toLowerCase() == line) return true;
    final needle = 'railings_line:$line';
    if (item.allTags.any((tag) => tag.toLowerCase() == needle)) return true;
    if (item.tag.trim().toLowerCase() == needle) return true;
    return false;
  }

  String? _windowMaterialFamily(String materialType) {
    final value = materialType.trim().toUpperCase();
    if (value.isEmpty) return null;
    if (value.contains('UPVC') || value.contains('PVC-U') || value.contains('PVCU')) {
      return 'upvc';
    }
    if (value.contains('ALUM')) return 'aluminum';
    return null;
  }

  bool _rawTextImpliesUpvc(String raw) {
    final text = raw.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    if (text.isEmpty) return false;
    if (text == 'upvc' || text == 'pvcu') return true;
    return text.contains('upvc');
  }

  bool _rawTextImpliesAluminum(String raw) {
    final text = raw.toLowerCase();
    return text.contains('aluminum') || text.contains('aluminium');
  }

  bool _itemHasWindowMaterial(_GalleryItemData item, String family) {
    bool scan(String? value) {
      if (value == null || value.isEmpty) return false;
      return family == 'upvc'
          ? _rawTextImpliesUpvc(value)
          : _rawTextImpliesAluminum(value);
    }

    if (item.allTags.any((tag) => scan(tag))) return true;
    if (scan(item.tag)) return true;
    if (scan(item.category)) return true;
    if (scan(item.subCategory)) return true;
    return false;
  }

  bool _itemHasExplicitUpvcAnywhere(_GalleryItemData item) {
    bool one(String? value) =>
        value != null && value.isNotEmpty && _rawTextImpliesUpvc(value);
    if (item.allTags.any(one)) return true;
    return one(item.tag) ||
        one(item.category) ||
        one(item.subCategory) ||
        one(item.title) ||
        one(item.description);
  }

  bool _itemHasExplicitAluminumAnywhere(_GalleryItemData item) {
    bool one(String? value) =>
        value != null && value.isNotEmpty && _rawTextImpliesAluminum(value);
    if (item.allTags.any(one)) return true;
    return one(item.tag) ||
        one(item.category) ||
        one(item.subCategory) ||
        one(item.title) ||
        one(item.description);
  }

  bool _windowMaterialMatchesRoute(_GalleryItemData item, String materialType) {
    final family = _windowMaterialFamily(materialType);
    if (family == null) return true;
    if (_itemHasWindowMaterial(item, family)) return true;
    final hasUpvc = _itemHasExplicitUpvcAnywhere(item);
    final hasAluminum = _itemHasExplicitAluminumAnywhere(item);
    if (!hasUpvc && !hasAluminum) return true;
    if (family == 'upvc') return !(hasAluminum && !hasUpvc);
    if (family == 'aluminum') return !(hasUpvc && !hasAluminum);
    return true;
  }

  bool _isWindowsGalleryItem(_GalleryItemData item) {
    final subId = item.subCategoryId.toLowerCase().trim();
    if (_kWindowGallerySubCategoryIds.contains(subId)) return true;
    final categoryId = item.categoryId.toLowerCase().trim();
    if (categoryId == 'windows' || categoryId == 'window') return true;
    final category = item.category.toLowerCase();
    if (category.contains('window')) return true;
    final title = item.title.toLowerCase();
    if (title.contains('window')) return true;
    return item.allTags.any((tag) {
      final value = tag.toLowerCase();
      return value == 'windows' ||
          value == 'window' ||
          value.startsWith('window_type:') ||
          value.startsWith('window_panels:') ||
          value.contains('single glaze') ||
          value.contains('double glaze');
    });
  }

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

  bool _matchesWindowSelection(
    _GalleryItemData item,
    String windowTypeId,
    String materialType,
    int panelCount,
  ) {
    if (!_isWindowsGalleryItem(item)) return false;
    if (!_windowMaterialMatchesRoute(item, materialType)) return false;

    if (windowTypeId.isNotEmpty) {
      final needle = 'window_type:$windowTypeId'.toLowerCase();
      final typeTags = item.allTags
          .map((tag) => tag.toLowerCase())
          .where((tag) => tag.startsWith('window_type:'))
          .toList();
      if (typeTags.isNotEmpty &&
          !item.allTags.any((tag) => tag.toLowerCase() == needle)) {
        return false;
      }
    }

    if (panelCount >= 1) {
      final hasPanelTag = item.allTags.any(
        (tag) => tag.toLowerCase().startsWith('window_panels:'),
      );
      if (hasPanelTag) {
        final needle = 'window_panels:$panelCount'.toLowerCase();
        if (!item.allTags.any((tag) => tag.toLowerCase() == needle)) {
          return false;
        }
      }
    }
    return true;
  }

  List<_GalleryItemData> _windowEstimateDisplayPool(List<_GalleryItemData> source) {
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
    final loose = source.where(_isWindowsGalleryItem).toList();
    if (loose.isNotEmpty) return loose;
    return List<_GalleryItemData>.from(source);
  }

  List<_FilterOption> get _categoryOptions => const [
    _FilterOption(id: 'doors_gate', label: 'Doors & Gates'),
    _FilterOption(id: 'windows', label: 'Windows'),
    _FilterOption(id: _kRailingsHubCategoryId, label: 'Railings & Grills'),
    _FilterOption(id: 'wardrobe_panels', label: 'Wardrobe & Panels'),
    _FilterOption(id: 'space_designer', label: 'Space Designer'),
    _FilterOption(id: 'ceilings', label: 'Ceilings'),
  ];

  List<_FilterOption> _subCategoryOptionsFor(String categoryId) {
    switch (categoryId) {
      case 'doors_gate':
        return const [
          _FilterOption(id: 'main_gate', label: 'Main Gate'),
          _FilterOption(id: 'entrance_door', label: 'Entrance Door'),
          _FilterOption(id: 'room_door', label: 'Room Door'),
        ];
      case 'windows':
        return const [
          _FilterOption(id: 'sliding_window', label: 'Sliding'),
          _FilterOption(id: 'open_hinged_window', label: 'Open Hinged'),
          _FilterOption(id: 'fixed_window', label: 'Fixed'),
        ];
      case _kRailingsHubCategoryId:
      case _kLegacyRailingsHubCategoryId:
        return const [
          _FilterOption(id: 'railings', label: 'Railings'),
          _FilterOption(id: 'safety_grills', label: 'Safety Grills'),
        ];
      case 'wardrobe_panels':
        return const [
          _FilterOption(id: 'kitchen_wardrobe', label: 'Kitchen Wardrobe'),
          _FilterOption(id: 'clothing_wardrobe', label: 'Clothing Wardrobe'),
          _FilterOption(id: 'aluminum_panel', label: 'Aluminum Panel'),
        ];
      case 'space_designer':
      case 'ceilings':
        return _kRoomGallerySubCategoryOptions;
      default:
        return const [];
    }
  }

  List<String> get _tagOptions {
    final seen = <String>{};
    for (final item in _items) {
      for (final tag in item.allTags) {
        if (isInspirationUserVisibleTag(tag)) seen.add(tag);
      }
    }
    return seen.toList()..sort();
  }

  String? _doorsGateSubCategoryForRoute(String? flowKind) {
    return switch (flowKind) {
      'mainGate' => 'main_gate',
      'entranceDoor' => 'entrance_door',
      'roomDoor' => 'room_door',
      _ => null,
    };
  }

  List<_GalleryItemData> _galleryItemsFromRepository() {
    return InspirationRepository.all
        .map(
          (product) => _GalleryItemData(
            id: product.id,
            title: product.title,
            tag: product.tag,
            allTags: product.allTags,
            displayTags: product.displayTags,
            description: product.description,
            imageUrl: product.imageUrl,
            fallbackImageUrl: product.fallbackImageUrl,
            galleryImageUrls: product.galleryImageUrls,
            category: product.category,
            categoryId: product.categoryId,
            subCategory: product.subcategory,
            subCategoryId: product.subCategoryId,
            productId: product.productId,
            initialAspectRatio: kPortraitPreviewAspectRatio,
          ),
        )
        .toList();
  }

  List<_GalleryItemData> _buildRawGalleryItems(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return docs.map((doc) {
      final data = doc.data();
      final targetApps = _readStringList(data['targetApps']);
      final visibleToFabricator = _isVisibleToFabricator(targetApps);
      if (!visibleToFabricator) return null;

      final title = (data['title'] ?? '').toString().trim();
      final galleryImageUrls = collectFirestoreImageUris(data);
      final hero = InspirationRepository.heroAndFallbackForGalleryTile(
        data,
        galleryImageUrls,
      );
      final imageUrl = hero.displayUri;
      if (imageUrl.isEmpty) return null;
      final allTags = _collectAllTags(data);
      final rawTags = _readStringList(data['tags']);

      return _GalleryItemData(
        id: doc.id,
        title: title.isEmpty ? 'Design ${doc.id.substring(0, 6)}' : title,
        tag: _extractPrimaryTag(data, allTags),
        allTags: allTags,
        displayTags: inspirationUserVisibleTags(rawTags),
        description: (data['description'] ?? '').toString().trim(),
        imageUrl: imageUrl,
        fallbackImageUrl: hero.fallbackUri,
        galleryImageUrls: galleryImageUrls,
        category: (data['category'] ?? '').toString().trim(),
        categoryId: (data['categoryId'] ?? '').toString().trim(),
        subCategory: (data['subCategory'] ?? '').toString().trim(),
        subCategoryId: (data['subCategoryId'] ?? '').toString().trim(),
        productId: (data['productId'] ?? '').toString().trim(),
        initialAspectRatio: kPortraitPreviewAspectRatio,
      );
    }).whereType<_GalleryItemData>().where((item) {
      return !inspirationRowIsArchitectureCategory(
        category: item.category,
        categoryId: item.categoryId,
        subCategory: item.subCategory,
        subCategoryId: item.subCategoryId,
        allTags: item.allTags,
      );
    }).toList();
  }

  List<_GalleryItemData> _buildProductGalleryItems(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return docs
        .map((doc) {
          final data = doc.data();
          final targetApps = _readStringList(data['targetApps']);
          final visibleToFabricator = _isVisibleToFabricator(targetApps);
          if (!visibleToFabricator) return null;

          final title = (data['title'] ?? data['name'] ?? '').toString().trim();
          final galleryImageUrls = collectFirestoreImageUris(data);
          final hero = InspirationRepository.heroAndFallbackForGalleryTile(
            data,
            galleryImageUrls,
          );
          final imageUrl = hero.displayUri;
          if (imageUrl.isEmpty) return null;

          final allTags = _collectAllTags(data);
          final category = (data['category'] ?? '').toString().trim();
          final categoryId = (data['categoryId'] ?? '').toString().trim();
          final subCategory = (data['subCategory'] ?? '').toString().trim();
          final subCategoryId = (data['subCategoryId'] ?? '').toString().trim();
          if (inspirationRowIsArchitectureCategory(
            category: category,
            categoryId: categoryId,
            subCategory: subCategory,
            subCategoryId: subCategoryId,
            allTags: allTags,
          )) {
            return null;
          }

          final rawTags = _readStringList(data['tags']);
          return _GalleryItemData(
            id: 'product:${doc.id}',
            title: title.isEmpty ? 'Product ${doc.id.substring(0, 6)}' : title,
            tag: _extractPrimaryTag(data, allTags),
            allTags: allTags,
            displayTags: inspirationUserVisibleTags(rawTags),
            description: (data['description'] ?? '').toString().trim(),
            imageUrl: imageUrl,
            fallbackImageUrl: hero.fallbackUri,
            galleryImageUrls: galleryImageUrls,
            category: category,
            categoryId: categoryId,
            subCategory: subCategory,
            subCategoryId: subCategoryId,
            productId: doc.id,
            initialAspectRatio: kPortraitPreviewAspectRatio,
          );
        })
        .whereType<_GalleryItemData>()
        .toList();
  }

  void _applyLoadedItems(List<_GalleryItemData> mapped) {
    if (!mounted) return;

    final isSpaceDesigner = _routeFlowKind == 'spaceDesigner';
    final isWardrobeFlow =
        _routeFlowKind == 'kitchenWardrobe' ||
        _routeFlowKind == 'clothingWardrobe';
    final isSafetyGrillsRoute = _routeFlowKind == 'safetyGrills';
    final doorsGateSubCategoryId = _doorsGateSubCategoryForRoute(_routeFlowKind);
    final scopedWindow =
        _routeFlowKind == 'windowEstimate' || _routeWindowEstimatesPresent;
    final isAluminumPanelRoute = _routeFlowKind == 'aluminumPanel';

    final scoped = isSpaceDesigner && _routeFlowLabel.isNotEmpty
        ? mapped
            .where(
              (item) =>
                  _matchesSpaceSelection(item, _routeFlowLabel, _routeSpaceRoomId),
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
                ? mapped
                    .where(
                      (item) =>
                          (item.categoryId == _kRailingsHubCategoryId ||
                              item.categoryId == _kLegacyRailingsHubCategoryId) &&
                          _matchesRailingsGrillsLine(item),
                    )
                    .toList()
                : doorsGateSubCategoryId != null
                    ? mapped
                        .where(
                          (item) => _matchesDoorsGateSubCategory(
                            item,
                            doorsGateSubCategoryId,
                          ),
                        )
                        .toList()
                    : scopedWindow
                        ? _windowEstimateDisplayPool(mapped)
                        : isAluminumPanelRoute
                            ? mapped
                                .where(
                                  (item) => _matchesAluminumPanelSelection(
                                    item,
                                    _routeWardrobeSubCategoryId,
                                  ),
                                )
                                .toList()
                            : mapped;

    final tagSet = <String>{};
    for (final item in scoped) {
      for (final tag in item.allTags) {
        if (isInspirationUserVisibleTag(tag)) tagSet.add(tag);
      }
      if (isInspirationUserVisibleTag(item.tag)) tagSet.add(item.tag);
    }
    final availableTags = tagSet.toList()..sort();

    InspirationRepository.replaceAll([
      for (final item in mapped)
        if (!inspirationRowIsArchitectureCategory(
          category: item.category,
          categoryId: item.categoryId,
          subCategory: item.subCategory,
          subCategoryId: item.subCategoryId,
          allTags: item.allTags,
        ))
          InspirationProduct(
            id: item.id,
            title: item.title,
            imageUrl: item.imageUrl ?? '',
            category: item.category,
            subcategory: item.subCategory,
            categoryId: item.categoryId,
            subCategoryId: item.subCategoryId,
            allTags: item.allTags,
            tag: item.tag,
            displayTags: item.displayTags,
            description: item.description,
            galleryImageUrls: item.galleryImageUrls,
            productId: item.productId,
            fallbackImageUrl: item.fallbackImageUrl ?? '',
          ),
    ]);

    if (_activeFilterCount == 0 && _filterCategoryId.isEmpty) {
      if (_routeFlowKind == 'windowEstimate' || _routeWindowEstimatesPresent) {
        _filterCategoryId = 'windows';
      } else if (_routeFlowKind == 'safetyGrills') {
        _filterCategoryId = _kRailingsHubCategoryId;
      } else if (_routeFlowKind == 'kitchenWardrobe' ||
          _routeFlowKind == 'clothingWardrobe' ||
          _routeFlowKind == 'aluminumPanel') {
        _filterCategoryId = 'wardrobe_panels';
      } else if (_routeFlowKind == 'spaceDesigner') {
        _filterCategoryId = 'space_designer';
      }
    }

    setState(() {
      _items = scoped;
      _filters = ['All', ...availableTags];
      if (_activeFilter != 'All' && !_filters.contains(_activeFilter)) {
        _activeFilter = 'All';
      }
      _loading = false;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uris = scoped
          .map((item) => item.imageUrl ?? '')
          .where((uri) => uri.trim().isNotEmpty)
          .toList(growable: false);
      unawaited(FirestoreImagePrecache.warmUris(context, uris, limit: 30));
    });
  }

  Future<void> _loadGalleryItems({bool forceRefresh = false}) async {
    if (!forceRefresh && _items.isNotEmpty) return;

    if (!forceRefresh && InspirationRepository.hasFreshSessionCache) {
      final cached = interleaveInspirationGalleryByCategory(
        _galleryItemsFromRepository(),
        (item) =>
            item.categoryId.trim().isNotEmpty ? item.categoryId : item.category,
      );
      _applyLoadedItems(cached);
      return;
    }

    try {
      setState(() {
        _loading = true;
        _error = '';
      });
      final sources = await fetchActiveInspirationSources();
      final galleryItems = _buildRawGalleryItems(sources.galleryDocs);
      final seenProductIds = galleryItems
          .map((item) => item.productId.trim())
          .where((id) => id.isNotEmpty)
          .toSet();
      final productItems = _buildProductGalleryItems(
        sources.productDocs,
      ).where((item) => !seenProductIds.contains(item.productId)).toList();
      final rawMapped = interleaveInspirationGalleryByCategory(
        <_GalleryItemData>[...galleryItems, ...productItems],
        (item) =>
            item.categoryId.trim().isNotEmpty ? item.categoryId : item.category,
      );
      _applyLoadedItems(rawMapped);
    } catch (e, st) {
      debugPrint('Inspiration gallery load failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (e is FirebaseException && e.code == 'failed-precondition') {
          _error =
              'Search index is still building. Try again in a few minutes.';
        } else if (e is FirebaseException &&
            (e.code == 'permission-denied' || e.code == 'unauthenticated')) {
          _error = 'You do not have access to the inspiration gallery.';
        } else {
          _error = 'Failed to load inspiration gallery.';
        }
      });
    }
  }

  void _removeAdvancedFilter(String label) {
    setState(() {
      if (_filterCategoryId.isNotEmpty) {
        final option =
            _categoryOptions.where((item) => item.id == _filterCategoryId).toList();
        if ((option.isNotEmpty ? option.first.label : _filterCategoryId) == label) {
          _filterCategoryId = '';
          _filterSubCategoryId = '';
          return;
        }
      }
      if (_filterSubCategoryId.isNotEmpty) {
        final option = _subCategoryOptionsFor(_filterCategoryId)
            .where((item) => item.id == _filterSubCategoryId)
            .toList();
        if ((option.isNotEmpty ? option.first.label : _filterSubCategoryId) ==
            label) {
          _filterSubCategoryId = '';
          return;
        }
      }
      if (_filterSelectedTags.contains(label)) {
        _filterSelectedTags.remove(label);
      }
    });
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
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) {
          final categories = _categoryOptions;
          final subCategories = _subCategoryOptionsFor(tempCatId);
          final tags = _tagOptions;
          return DraggableScrollableSheet(
            initialChildSize: 0.62,
            minChildSize: 0.4,
            maxChildSize: 0.92,
            expand: false,
            builder: (sheetContext, scrollController) => Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBackground : Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(data.sr(20)),
                ),
              ),
              child: Column(
                children: [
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
                    color:
                        isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB),
                  ),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: EdgeInsets.fromLTRB(
                        data.sx(20),
                        data.sy(16),
                        data.sx(20),
                        data.sy(8),
                      ),
                      children: [
                        if (categories.isNotEmpty) ...[
                          _filterLabel('Category', data),
                          SizedBox(height: data.sy(10)),
                          Wrap(
                            spacing: data.sx(8),
                            runSpacing: data.sy(8),
                            children: categories.map((category) {
                              final selected = tempCatId == category.id;
                              return _filterChip(
                                label: category.label,
                                selected: selected,
                                data: data,
                                onTap: () => setSheet(() {
                                  tempCatId = selected ? '' : category.id;
                                  tempSubCatId = '';
                                }),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: data.sy(20)),
                        ],
                        if (subCategories.isNotEmpty) ...[
                          _filterLabel('Sub-category', data),
                          SizedBox(height: data.sy(10)),
                          Wrap(
                            spacing: data.sx(8),
                            runSpacing: data.sy(8),
                            children: subCategories.map((subCategory) {
                              final selected = tempSubCatId == subCategory.id;
                              return _filterChip(
                                label: subCategory.label,
                                selected: selected,
                                data: data,
                                onTap: () => setSheet(
                                  () => tempSubCatId =
                                      selected ? '' : subCategory.id,
                                ),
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
                                  if (selected) {
                                    tempTags.remove(tag);
                                  } else {
                                    tempTags.add(tag);
                                  }
                                }),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: data.sy(8)),
                        ],
                      ],
                    ),
                  ),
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
                          Navigator.of(sheetContext).pop();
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
  }) =>
      InkWell(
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
    final flowKind = RouteArgs.string(args, 'flowKind');
    final flowLabel = RouteArgs.string(args, 'flowLabel') ?? '';
    final materialType = RouteArgs.string(args, 'materialType') ?? '';
    final homeownerEstimateName = RouteArgs.string(args, 'estimateName');
    final folderIconId = EstimateFolderIcons.resolvedIdFromArgumentsMap(args);
    final hideProductActions =
        (flowKind == null &&
            windowEstimates == null &&
            _routeWardrobeSubCategoryId.isEmpty &&
            _routeSpaceRoomId.isEmpty &&
            _routeExteriorPlotId.isEmpty &&
            _routeCeilingRoomId.isEmpty &&
            flowLabel.isEmpty) ||
        flowKind == 'entranceDoor' ||
        flowKind == 'roomDoor' ||
        flowKind == 'kitchenWardrobe' ||
        flowKind == 'clothingWardrobe' ||
        flowKind == 'spaceDesigner';

    context.pushNamed(
      AppRouter.fabricatorInspirationProductDetails,
      extra: {
        'designId': item.id,
        'productId': item.productId,
        'title': item.title,
        'previewImageUrl': item.imageUrl,
        'fallbackImageUrl': item.fallbackImageUrl,
        'galleryImageUrls': item.galleryImageUrls,
        'description': item.description,
        'displayTags': item.displayTags,
        'windowEstimates': windowEstimates,
        'materialType': materialType,
        'isSafetyGrillsFlow': flowKind == 'safetyGrills',
        'isMainGateFlow': flowKind == 'mainGate',
        'flowKind': flowKind,
        'flowLabel': flowLabel,
        'railingsGrillsLine': RouteArgs.string(args, 'railingsGrillsLine'),
        'spaceRoomId': _routeSpaceRoomId,
        'exteriorPlotId': _routeExteriorPlotId,
        'ceilingRoomId': _routeCeilingRoomId,
        'wardrobeSubCategoryId': _routeWardrobeSubCategoryId,
        'windowTypeId': _routeWindowTypeId,
        'windowPanelCount': _routeWindowPanelCount,
        'hideProductActions': hideProductActions,
        if (homeownerEstimateName != null &&
            homeownerEstimateName.trim().isNotEmpty)
          'homeownerEstimateName': homeownerEstimateName.trim(),
        'folderIconId': folderIconId,
        'selectedWindowIndex': RouteArgs.intValue(args, 'selectedWindowIndex') ?? 0,
        if (flowKind == 'aluminumPanel') ...{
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
    setState(() {
      DesignWishlist.instance.toggle(designId: item.id, title: item.title);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final windowEstimates = args['windowEstimates'];
    final flowKind = RouteArgs.string(args, 'flowKind');
    final flowLabel = RouteArgs.string(args, 'flowLabel') ?? '';
    final isDirectFromHomeGallery =
        flowKind == null &&
        windowEstimates == null &&
        _routeWardrobeSubCategoryId.isEmpty &&
        _routeSpaceRoomId.isEmpty &&
        _routeExteriorPlotId.isEmpty &&
        _routeCeilingRoomId.isEmpty &&
        flowLabel.isEmpty;
    final isSpaceDesignerFlow = flowKind == 'spaceDesigner';
    final isWardrobeFlow =
        flowKind == 'kitchenWardrobe' || flowKind == 'clothingWardrobe';
    final isSafetyGrillsFlow = flowKind == 'safetyGrills';
    final isWindowEstimateFlow =
        flowKind == 'windowEstimate' || (flowKind == null && windowEstimates != null);
    final isAluminumPanelFlow = flowKind == 'aluminumPanel';
    final doorsGateSubCategoryId = _doorsGateSubCategoryForRoute(flowKind);
    final query = _searchController.text.trim().toLowerCase();

    final displayFilters = isDirectFromHomeGallery
        ? _filters
        : _filters.where((filter) => filter.toLowerCase() != 'all').toList();

    final baseItems = isSpaceDesignerFlow && _routeFlowLabel.isNotEmpty
        ? _items
            .where(
              (item) =>
                  _matchesSpaceSelection(item, _routeFlowLabel, _routeSpaceRoomId),
            )
            .toList()
        : isWardrobeFlow &&
                (_routeFlowLabel.isNotEmpty ||
                    _routeWardrobeSubCategoryId.isNotEmpty)
            ? _items
                .where(
                  (item) => _matchesWardrobeSelection(
                    item,
                    flowKind ?? '',
                    _routeFlowLabel,
                    _routeWardrobeSubCategoryId,
                  ),
                )
                .toList()
            : isSafetyGrillsFlow
                ? _items
                    .where(
                      (item) =>
                          (item.categoryId == _kRailingsHubCategoryId ||
                              item.categoryId == _kLegacyRailingsHubCategoryId) &&
                          _matchesRailingsGrillsLine(item),
                    )
                    .toList()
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
                                  (item) => _matchesAluminumPanelSelection(
                                    item,
                                    _routeWardrobeSubCategoryId,
                                  ),
                                )
                                .toList()
                            : _items;

    final advancedItems = _activeFilterCount == 0
        ? baseItems
        : baseItems.where((item) {
            if (_filterCategoryId.isNotEmpty) {
              final wantWindows = _filterCategoryId == 'windows';
              final wantRailingsHub = _filterCategoryId == _kRailingsHubCategoryId;
              final categoryOk = wantRailingsHub
                  ? item.categoryId == _kRailingsHubCategoryId ||
                      item.categoryId == _kLegacyRailingsHubCategoryId
                  : (item.categoryId == _filterCategoryId ||
                      (wantWindows && _isWindowsGalleryItem(item)));
              if (!categoryOk) return false;
            }
            if (_filterSubCategoryId.isNotEmpty &&
                item.subCategoryId != _filterSubCategoryId) {
              return false;
            }
            if (_filterSelectedTags.isNotEmpty &&
                !_filterSelectedTags.any(
                  (chip) =>
                      item.allTags.any((tag) => _filterChipMatchesTag(tag, chip)) ||
                      _filterChipMatchesTag(item.tag, chip),
                )) {
              return false;
            }
            return true;
          }).toList();

    final filteredItems = advancedItems.where((item) {
      final matchesFilter = _activeFilter == 'All' ||
          _filterChipMatchesTag(item.tag, _activeFilter) ||
          item.allTags.any((tag) => _filterChipMatchesTag(tag, _activeFilter));
      final matchesSearch = query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.subCategory.toLowerCase().contains(query) ||
          item.tag.toLowerCase().contains(query) ||
          item.allTags.any((tag) => tag.toLowerCase().contains(query));
      return matchesFilter &&
          matchesSearch &&
          (item.imageUrl ?? '').trim().isNotEmpty;
    }).toList();

    final galleryShowsEmptyPlaceholder =
        !_loading && filteredItems.isEmpty && _error.isEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBackground =
        isDark ? AppColors.darkBackground : const Color(0xFFF0F5F3);

    return ResponsivePage(
      designWidth: FabricatorInspirationGalleryPage._designWidth,
      designHeight: FabricatorInspirationGalleryPage._designHeight,
      backgroundColor: pageBackground,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        final navBottomPad = EdgeInsets.only(
          bottom: data.fabricatorBottomNavOuterHeight + data.sy(8),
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
                          ? AppColors.darkSurface
                          : const Color(0xFFF0F5F3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(height: data.sy(59)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                            child: _buildHeader(context, data),
                          ),
                          SizedBox(height: data.sy(12)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: data.sx(8)),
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
                          if (displayFilters.isNotEmpty || _activeFilterCount > 0) ...[
                            SizedBox(height: data.sy(4)),
                            SizedBox(
                              height: data.sy(38).clamp(34.0, 42.0),
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                physics: const ClampingScrollPhysics(),
                                padding: EdgeInsets.symmetric(horizontal: data.sx(8)),
                                children: [
                                  for (final label in _appliedAdvancedFilters)
                                    _topChip(
                                      context,
                                      data,
                                      label: label,
                                      selected: true,
                                      onTap: () => _removeAdvancedFilter(label),
                                    ),
                                  if (_activeFilter != 'All' &&
                                      !_appliedAdvancedFilters.contains(_activeFilter))
                                    _topChip(
                                      context,
                                      data,
                                      label: _activeFilter,
                                      selected: true,
                                      onTap: () => setState(() => _activeFilter = 'All'),
                                    ),
                                  for (final filter in displayFilters)
                                    if (filter != 'All' &&
                                        !_appliedAdvancedFilters.contains(filter) &&
                                        filter != _activeFilter &&
                                        isInspirationUserVisibleTag(filter))
                                      _topChip(
                                        context,
                                        data,
                                        label: filter,
                                        selected: false,
                                        onTap: () =>
                                            setState(() => _activeFilter = filter),
                                      ),
                                ],
                              ),
                            ),
                          ],
                          SizedBox(height: data.sy(6)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ClipRect(
                        child: galleryShowsEmptyPlaceholder
                            ? Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: data.sx(24)),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.image_search_rounded,
                                        size: data.sr(52).clamp(44.0, 56.0),
                                        color: const Color(0xFFD1D5DB),
                                      ),
                                      SizedBox(height: data.sy(14)),
                                      Text(
                                        'No designs found',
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
                                ),
                              )
                            : MasonryGridView.builder(
                                physics: const ClampingScrollPhysics(),
                                padding: navBottomPad.add(
                                  EdgeInsets.only(
                                    left: data.sx(8),
                                    right: data.sx(8),
                                  ),
                                ),
                                gridDelegate:
                                    const SliverSimpleGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                ),
                                mainAxisSpacing: data.sy(12),
                                crossAxisSpacing: data.sx(12),
                                itemCount: filteredItems.length,
                                itemBuilder: (context, index) {
                                  final item = filteredItems[index];
                                  final screenWidth = MediaQuery.sizeOf(context).width;
                                  final totalHorizontalPadding =
                                      data.sx(8) * 2 + data.sx(12);
                                  final tileWidth =
                                      ((screenWidth - totalHorizontalPadding) / 2)
                                          .ceilToDouble();
                                  return RepaintBoundary(
                                    child: _GalleryCard(
                                      data: data,
                                      item: item,
                                      tileWidth: tileWidth,
                                      isLiked: DesignWishlist.instance.isSaved(item.id),
                                      onTap: () => _onTapGalleryItem(item),
                                      onToggleLike: () => _onToggleLike(item),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
                if (_loading)
                  Positioned.fill(
                    child: ColoredBox(
                      color: pageBackground.withValues(alpha: isDark ? 0.84 : 0.7),
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF4E8F70),
                          strokeWidth: 2.5,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: FabricatorBottomNav(
                    data: data,
                    activeTab: FabricatorNavTab.home,
                    disableActiveState: true,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _topChip(
    BuildContext context,
    ResponsivePageData data, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(right: data.sx(8)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(20)),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.primaryGrGradient : null,
            color: selected
                ? null
                : (isDark ? AppColors.darkSurfaceElevated : Colors.white),
            borderRadius: BorderRadius.circular(data.sr(20)),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : (isDark ? AppColors.darkBorder : const Color(0xFFE5E5E5)),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected
                    ? Colors.white
                    : (isDark ? AppColors.darkMutedText : const Color(0xFF646464)),
                fontWeight: FontWeight.w500,
                fontSize: data.sp(13).clamp(11.0, 13.0),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ResponsivePageData data) {
    final foreground = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkText
        : Colors.black;
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: 'Inspiration Gallery',
      foregroundColor: foreground,
      onBack: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }
        context.goNamed(
          AppRouter.fabricatorInterface,
        );
      },
    );
  }

  Widget _buildSearchBar(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: data.sy(49).clamp(46.0, 52.0),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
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
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: 'Search Designs...',
                hintStyle: TextStyle(
                  color: isDark ? AppColors.darkMutedText : const Color(0xFF9CA3AF),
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
          InkWell(
            onTap: () => _showFilterSheet(context, data),
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Padding(
              padding: EdgeInsets.all(data.sr(4)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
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

class _GalleryCard extends StatelessWidget {
  const _GalleryCard({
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryGalleryUri = item.galleryImageUrls
        .map((uri) => uri.trim())
        .firstWhere((uri) => uri.isNotEmpty, orElse: () => '');
    final fallbackUri = (item.fallbackImageUrl ?? '').trim();
    final preferredImageUri = primaryGalleryUri.isNotEmpty
        ? primaryGalleryUri
        : fallbackUri.isNotEmpty
        ? fallbackUri
        : (item.imageUrl ?? '');

    return FutureBuilder<double>(
      future: resolveFirestorePreviewAspectRatio(
        preferredImageUri,
        fallbackUri: fallbackUri,
      ),
      initialData: item.initialAspectRatio,
      builder: (context, snapshot) {
        final ratio = (snapshot.data ?? item.initialAspectRatio).clamp(
          kPortraitPreviewAspectRatio,
          kSquarePreviewAspectRatio,
        );
        final memPx = (tileWidth * MediaQuery.devicePixelRatioOf(context)).round();
        final memCacheHeight = (memPx / ratio).round();

        return InkWell(
          onTap: onTap,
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
                  if (preferredImageUri.trim().isNotEmpty)
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) => FirestoreImage(
                          uri: preferredImageUri,
                          fit: BoxFit.cover,
                          width: constraints.maxWidth,
                          height: constraints.maxHeight,
                          memCacheWidth: memPx,
                          memCacheHeight: memCacheHeight,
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
                      onTap: onToggleLike,
                      child: Icon(
                        isLiked ? Icons.favorite : Icons.favorite_border_rounded,
                        color: isLiked ? const Color(0xFFE74C5B) : Colors.white,
                        size: data.sr(24).clamp(20.0, 24.0),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
    required this.category,
    required this.categoryId,
    required this.subCategory,
    required this.subCategoryId,
    this.imageUrl,
    this.fallbackImageUrl,
    this.galleryImageUrls = const [],
    this.productId = '',
    this.initialAspectRatio = kPortraitPreviewAspectRatio,
  });

  final String id;
  final String title;
  final String tag;
  final List<String> allTags;
  final List<String> displayTags;
  final String description;
  final String? imageUrl;
  final String? fallbackImageUrl;
  final List<String> galleryImageUrls;
  final String category;
  final String categoryId;
  final String subCategory;
  final String subCategoryId;
  final String productId;
  final double initialAspectRatio;
}



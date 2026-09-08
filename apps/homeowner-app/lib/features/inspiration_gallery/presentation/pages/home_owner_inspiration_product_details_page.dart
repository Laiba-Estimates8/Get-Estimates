import 'package:app/app/router/app_router.dart';
import 'package:app/app/router/homeowner_shell_route_names.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:go_router/go_router.dart';
import 'package:app/features/estimates/windows/presentation/support/window_estimate_new_tab_seed.dart';
import 'package:app/features/estimates/windows/domain/support/window_product_tag_defaults.dart';
import 'package:app/features/messaging/domain/entities/product_share.dart';
import 'package:app/features/messaging/presentation/widgets/product_share_sheet.dart';
import 'package:app/features/inspiration_gallery/domain/entities/architecture_gallery_slide.dart';
import 'package:app/features/checkout/domain/entities/checkout_cart_item.dart';
import 'package:app/features/checkout/data/stores/cart_store.dart';
import 'package:app/features/checkout/data/stores/user_purchased_assets_store.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';
import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_presentation_support.dart';
import 'package:app/features/inspiration_gallery/domain/support/inspiration_user_visible_tags.dart';
import 'package:app/features/inspiration_gallery/domain/support/inspiration_description_html.dart';
import 'package:app/features/inspiration_gallery/presentation/support/homeowner_inspiration_feature_access.dart';
import 'package:app/shared/presentation/home_owner_nav_bar_metrics.dart';
import 'package:app/shared/widgets/summary/home_owner_full_screen_image_gallery.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_image_tile.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/shared/widgets/app_message_popup.dart';

import 'dart:async' show unawaited, StreamSubscription;
import 'package:get_estimates_media/get_estimates_media.dart'
    show isCarouselThumbnailUri;
import '../cubit/carousel_product_cubit.dart';
import '../support/carousel_product_route_data.dart';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

const double _kInspProductDetailsDesignW = 375.0;
const double _kInspProductDetailsDesignH = 812.0;

/// Matches [_buildHero] carousel height (`data.sy(380).clamp(320, 390)`).
const double _kHeroCarouselLogicalHeight = 430.0;
const double _kTabletHeroMinWidth = 600.0;
const double _kTabletHeroSquareAspectRatio = 1.0;
const double _kTabletHeroPortraitAspectRatio = 4.0 / 5.0;
const Duration _kFirestoreProductFetchTimeout = Duration(seconds: 30);

/// Warm every slide URI (product galleries are typically under 20 images).
const int _kPrecacheAllSlidesLimit = 999;

String _decodeDescriptionHtmlText(String value) {
  return value
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'");
}

/// Route arguments, parsed from [Map] in a [Future.microtask] (not in [AppRouter]).
@immutable
class _InspirationProductDetailsViewModel {
  const _InspirationProductDetailsViewModel({
    required this.designId,
    this.productId,
    required this.title,
    this.windowEstimates,
    this.previewImageAsset,
    this.previewImageUrl,
    this.previewImageAssets,
    this.arModelUrl,
    this.fallbackImageUrl = '',
    this.galleryImageUrls = const <String>[],
    this.architectureImageKinds = const <String>[],
    this.architectureLayoutLocked = const <bool>[],
    this.sourcePayload = const <String, dynamic>{},
    this.architectUid,
    this.architectName,
    this.hasArchitectTag = false,
    this.description = '',
    this.descriptionHtml = '',
    this.displayTags = const [],
    this.technicalTags = const [],
    this.materialType = 'Aluminum',
    this.isSafetyGrillsFlow = false,
    this.isMainGateFlow = false,
    this.isEntranceDoorFlow = false,
    this.isRoomDoorFlow = false,
    this.isCeilingsFlow = false,
    this.flowKind,
    this.flowLabel,
    this.railingsGrillsLine,
    this.ceilingRoomId,
    this.hideActionButtons = false,
    this.forceGalleryBackRoute = false,
    this.galleryFirstToMeasurements = false,
    this.boardEstimateMode = false,
    this.boardEstimateId,
    this.boardDesignMode = false,
    this.boardDesignInitiallySaved = false,
    this.onBoardDesignToggle,

    this.inspirationGalleryBackArguments = const <String, dynamic>{},
    this.homeownerEstimateName,
    this.folderIconId = EstimateFolderIcons.defaultId,
    this.selectedWindowIndexForGallery = 0,
    this.aluminumPanelCount,
    this.aluminumSelectedPanelIndex,
    this.aluminumLengthText,
    this.aluminumHeightText,
    this.aluminumPanelDrafts = const <Map<String, dynamic>>[],
  });

  final String designId;
  final String? productId;
  final String title;
  final List<dynamic>? windowEstimates;
  final String? previewImageAsset;
  final String? previewImageUrl;
  final List<String>? previewImageAssets;
  final String? arModelUrl;

  /// Full-size URL to retry with when [previewImageUrl] is a thumbnail that 404s
  /// (resize extension may not have finished writing the thumbnail yet).
  final String fallbackImageUrl;

  /// All gallery URLs from the [_GalleryItemData], forwarded so the hero
  /// PageView can show every product image immediately — without waiting for
  /// the async `products/{id}` doc fetch in [_loadMaterialPriceFromProduct].
  final List<String> galleryImageUrls;

  /// Architecture metadata aligned to [galleryImageUrls] when forwarded from
  /// `inspiration_gallery` before the linked `products/{id}` fetch completes.
  final List<String> architectureImageKinds;
  final List<bool> architectureLayoutLocked;
  final Map<String, dynamic> sourcePayload;
  final String? architectUid;
  final String? architectName;
  final bool hasArchitectTag;

  final String description;
  final String descriptionHtml;
  final List<String> displayTags;
  final List<String> technicalTags;
  final String materialType;
  final bool isSafetyGrillsFlow;
  final bool isMainGateFlow;
  final bool isEntranceDoorFlow;
  final bool isRoomDoorFlow;
  final bool isCeilingsFlow;
  final String? flowKind;
  final String? flowLabel;

  /// `railings` / `safety_grills` from the Railings & Grills hub for dynamic copy.
  final String? railingsGrillsLine;

  /// e.g. `kitchen` from Ceilings hub.
  final String? ceilingRoomId;
  final bool hideActionButtons;
  final bool forceGalleryBackRoute;
  final bool galleryFirstToMeasurements;
  final bool boardEstimateMode;
  final String? boardEstimateId;
  final bool boardDesignMode;
  final bool boardDesignInitiallySaved;
  final ValueChanged<Map<String, dynamic>>? onBoardDesignToggle;
  final Map<String, dynamic> inspirationGalleryBackArguments;
  final String? homeownerEstimateName;
  final String folderIconId;
  final int selectedWindowIndexForGallery;
  final int? aluminumPanelCount;
  final int? aluminumSelectedPanelIndex;
  final String? aluminumLengthText;
  final String? aluminumHeightText;
  final List<Map<String, dynamic>> aluminumPanelDrafts;

  factory _InspirationProductDetailsViewModel.parse(Map<String, dynamic> args) {
    final galleryBackArgs = Map<String, dynamic>.from(args)
      ..remove('designId')
      ..remove('title')
      ..remove('previewImageAsset')
      ..remove('previewImageUrl')
      ..remove('previewImageAssets')
      ..remove('architectureImageKinds')
      ..remove('architectureLayoutLocked')
      ..remove('sourcePayload')
      ..remove('architectUid')
      ..remove('architectName')
      ..remove('hasArchitectTag')
      ..remove('description')
      ..remove('descriptionHtml')
      ..remove('displayTags')
      ..remove('technicalTags')
      ..remove('homeownerEstimateName')
      ..remove('folderIconCodePoint')
      ..remove('folderIconId');
    final rawDisplayTags = args['displayTags'];
    final displayTags = inspirationUserVisibleTags(
      rawDisplayTags is List
          ? rawDisplayTags.map((e) => e.toString())
          : const <String>[],
    );
    final technicalTags =
        (args['technicalTags'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        const <String>[];
    final rawAlDrafts = args['panelDrafts'];
    final aluminumPanelDrafts = <Map<String, dynamic>>[];
    if (rawAlDrafts is List) {
      for (final e in rawAlDrafts) {
        if (e is Map) {
          aluminumPanelDrafts.add(Map<String, dynamic>.from(e));
        }
      }
    }
    final fallbackImageUrl = (args['fallbackImageUrl'] as String?) ?? '';
    final galleryImageUrls =
        (args['galleryImageUrls'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    final architectureImageKinds =
        (args['architectureImageKinds'] as List?)
            ?.map((e) => e.toString().trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    final architectureLayoutLocked =
        (args['architectureLayoutLocked'] as List?)
            ?.map((e) => e == true || e == 1 || e == 'true' || e == '1')
            .toList() ??
        const <bool>[];
    final sourcePayload = args['sourcePayload'] is Map
        ? Map<String, dynamic>.from(args['sourcePayload'] as Map)
        : const <String, dynamic>{};
    final architect = _architectAttributionFromMap({...sourcePayload, ...args});
    final description = RouteArgs.string(args, 'description') ?? '';
    final descriptionHtml = adaptiveInspirationDescriptionHtml(
      html: RouteArgs.string(args, 'descriptionHtml') ?? '',
      text: description,
    );
    return _InspirationProductDetailsViewModel(
      designId: RouteArgs.string(args, 'designId') ?? 'metallic-silver-gate',
      productId: RouteArgs.string(args, 'productId'),
      title: RouteArgs.string(args, 'title') ?? 'Metallic Silver Gate',
      windowEstimates: RouteArgs.list(args, 'windowEstimates'),
      previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
      previewImageUrl: RouteArgs.string(args, 'previewImageUrl'),
      previewImageAssets: RouteArgs.stringList(args, 'previewImageAssets'),
      arModelUrl: RouteArgs.string(args, 'arModelUrl'),
      fallbackImageUrl: fallbackImageUrl,
      galleryImageUrls: galleryImageUrls,
      architectureImageKinds: architectureImageKinds,
      architectureLayoutLocked: architectureLayoutLocked,
      sourcePayload: sourcePayload,
      architectUid: architect.uid,
      architectName: architect.name,
      hasArchitectTag: architect.tagged,
      description: description,
      descriptionHtml: descriptionHtml,
      displayTags: displayTags,
      technicalTags: technicalTags,
      materialType: RouteArgs.string(args, 'materialType') ?? 'Aluminum',
      isSafetyGrillsFlow:
          RouteArgs.boolValue(args, 'isSafetyGrillsFlow') ?? false,
      isMainGateFlow: RouteArgs.boolValue(args, 'isMainGateFlow') ?? false,
      isEntranceDoorFlow:
          RouteArgs.boolValue(args, 'isEntranceDoorFlow') ?? false,
      isRoomDoorFlow: RouteArgs.boolValue(args, 'isRoomDoorFlow') ?? false,
      isCeilingsFlow: RouteArgs.boolValue(args, 'isCeilingsFlow') ?? false,
      flowKind: RouteArgs.string(args, 'flowKind'),
      flowLabel: RouteArgs.string(args, 'flowLabel'),
      railingsGrillsLine: RouteArgs.string(args, 'railingsGrillsLine'),
      ceilingRoomId: RouteArgs.string(args, 'ceilingRoomId'),
      hideActionButtons:
          RouteArgs.boolValue(args, 'hideProductActions') ?? false,
      forceGalleryBackRoute:
          RouteArgs.boolValue(args, 'forceGalleryBackRoute') ?? false,
      galleryFirstToMeasurements:
          RouteArgs.boolValue(args, 'galleryFirstToMeasurements') ?? false,
      boardEstimateMode:
          RouteArgs.boolValue(args, 'boardEstimateMode') ?? false,
      boardEstimateId: RouteArgs.string(args, 'boardEstimateId'),
      boardDesignMode: RouteArgs.boolValue(args, 'boardDesignMode') ?? false,
      boardDesignInitiallySaved:
          RouteArgs.boolValue(args, 'boardDesignInitiallySaved') ?? false,
      onBoardDesignToggle:
          args['onBoardDesignToggle'] as ValueChanged<Map<String, dynamic>>?,
      inspirationGalleryBackArguments: galleryBackArgs,
      homeownerEstimateName: RouteArgs.string(args, 'homeownerEstimateName'),
      folderIconId: EstimateFolderIcons.resolvedIdFromArgumentsMap(args),
      selectedWindowIndexForGallery:
          RouteArgs.intValue(args, 'selectedWindowIndex') ?? 0,
      aluminumPanelCount: RouteArgs.intValue(args, 'panelCount'),
      aluminumSelectedPanelIndex: RouteArgs.intValue(
        args,
        'selectedPanelIndex',
      ),
      aluminumLengthText: RouteArgs.string(args, 'length'),
      aluminumHeightText: RouteArgs.string(args, 'height'),
      aluminumPanelDrafts: aluminumPanelDrafts,
    );
  }
}

class _ArchitectAttribution {
  const _ArchitectAttribution({this.uid, this.name, required this.tagged});
  final String? uid;
  final String? name;
  final bool tagged;
}

_ArchitectAttribution _architectAttributionFromMap(Map<String, dynamic> data) {
  final architectObject = data['architect'] is Map
      ? Map<String, dynamic>.from(data['architect'] as Map)
      : const <String, dynamic>{};
  final normalizedData = <String, dynamic>{...architectObject, ...data};
  final tags = <String>[];
  for (final key in ['tags', 'allTags', 'displayTags', 'technicalTags']) {
    final raw = normalizedData[key];
    if (raw is List) {
      tags.addAll(raw.map((value) => value.toString()));
    } else if (raw is String && raw.trim().isNotEmpty) {
      tags.add(raw);
    }
  }
  final normalizedTags = tags
      .map((tag) => tag.trim().toLowerCase())
      .where((tag) => tag.isNotEmpty)
      .toSet();
  final role =
      '${normalizedData['role'] ?? normalizedData['ownerRole'] ?? normalizedData['createdByRole'] ?? ''}'
          .trim()
          .toLowerCase();
  final architectTag = '${normalizedData['architectTag'] ?? ''}'
      .trim()
      .toLowerCase();
  final explicitTag =
      normalizedData['architectTag'] == true ||
      architectTag == 'architect' ||
      normalizedData['isArchitectDesign'] == true ||
      normalizedTags.contains('architect') ||
      normalizedTags.contains('role:architect') ||
      normalizedTags.contains('architect:design') ||
      role == 'architect';
  final uid =
      '${normalizedData['architectUid'] ?? normalizedData['architectId'] ?? ''}'
          .trim();
  final name =
      '${normalizedData['architectName'] ?? normalizedData['designerName'] ?? ''}'
          .trim();
  return _ArchitectAttribution(
    uid: uid.isEmpty ? null : uid,
    name: name.isEmpty ? null : name,
    tagged: explicitTag && (uid.isNotEmpty || name.isNotEmpty),
  );
}

class HomeOwnerInspirationProductDetailsPage extends StatefulWidget {
  const HomeOwnerInspirationProductDetailsPage({
    super.key,
    required this.routeArguments,
  });

  final Map<String, dynamic> routeArguments;

  @override
  State<HomeOwnerInspirationProductDetailsPage> createState() =>
      _HomeOwnerInspirationProductDetailsPageState();
}

class _HomeOwnerInspirationProductDetailsPageState
    extends State<HomeOwnerInspirationProductDetailsPage> {
  bool get _showArNavigationAction => false;

  _InspirationProductDetailsViewModel? _vm;
  final _carouselProduct =
      HomeownerInspirationFeatureAccess.createCarouselProductCubit();
  StreamSubscription<CarouselProductState>? _carouselSubscription;
  CarouselProductState _carouselState = const CarouselProductState();

  void _onCarouselProduct(CarouselProductState state) {
    if (!mounted) return;
    setState(() {
      _carouselState = state;
      if (state.product != null) {
        _vm = _InspirationProductDetailsViewModel.parse({
          ...widget.routeArguments,
          ...carouselProductRouteData(state.product!),
        });
      }
    });
    if (state.product != null) {
      _precacheAroundActiveImage();
      _resolveActiveHeroAspectRatio();
      _loadMaterialPriceFromProduct();
    }
  }

  _InspirationProductDetailsViewModel get w => _vm!;

  double? _materialPricePerSqft;
  bool _boardDesignSaved = false;

  /// Listed PKR price on `products/{id}` from admin upload (`price`), when present.
  int? _productListedPricePkr;

  bool _productPriceFetchComplete = false;

  static final _pkrFormatter = NumberFormat('#,##0');

  /// From `products/{id}.tags` after load (`pillar:with_ms_pillar`, etc.).
  String? _pillarUiLabelFromProduct;

  static String? _pillarIdFromProductTags(dynamic tags) {
    if (tags is! List) return null;
    for (final t in tags) {
      final s = t.toString();
      const prefix = 'pillar:';
      if (s.startsWith(prefix)) {
        return s.substring(prefix.length).trim();
      }
    }
    return null;
  }

  /// Firestore pillar id under [materialPricesByPillar]; matches dimensions dropdown labels.
  static String? _pillarUiLabelFromProductTags(dynamic tags) {
    final id = _pillarIdFromProductTags(tags);
    switch (id) {
      case 'with_ms_pillar':
        return 'With MS Pillar';
      case 'without_ms_pillar':
        return 'Without MS Pillar';
      case 'automatic':
        return 'Automatic';
      default:
        return null;
    }
  }

  static double? _materialPriceFromProductDoc(Map<String, dynamic> data) {
    final map = data['materialPricesByPillar'];
    final pillarId = _pillarIdFromProductTags(data['tags']);
    if (map is Map && pillarId != null && pillarId.isNotEmpty) {
      final row = map[pillarId];
      if (row is num && row >= 0) return row.toDouble();
    }
    final leg = data['materialPricePerSqft'];
    if (leg is num && leg >= 0) return leg.toDouble();
    return null;
  }

  static int? _listedPricePkrFromProductData(Map<String, dynamic> data) {
    final listed = data['price'];
    if (listed == null) return null;
    if (listed is num && listed >= 0) return listed.round();
    if (listed is String) {
      final trimmed = listed.trim();
      if (trimmed.isEmpty) return null;
      final parsed = int.tryParse(trimmed);
      if (parsed != null && parsed >= 0) return parsed;
      final asDouble = double.tryParse(trimmed);
      if (asDouble != null && asDouble >= 0) return asDouble.round();
    }
    return null;
  }

  Future<String?> _resolveLinkedProductId() async {
    final fromRoute = w.productId?.trim() ?? '';
    if (fromRoute.isNotEmpty) return fromRoute;

    final designId = w.designId.trim();
    if (designId.isEmpty) return null;

    try {
      final data = await fetchInspirationGalleryDocumentData(
        designId,
      ).timeout(_kFirestoreProductFetchTimeout);
      final pid = (data?['productId'] ?? '').toString().trim();
      return pid.isEmpty ? null : pid;
    } catch (_) {
      return null;
    }
  }

  /// Filled from `products/{productId}` gallery metadata (architecture uses per-slide lock flags).
  List<ArchitectureGallerySlide> _productGallerySlides = const [];
  String? _architectUid;
  String? _architectName;
  bool _hasArchitectTag = false;

  List<String> get _visibleDisplayTags =>
      inspirationUserVisibleTags(w.displayTags);

  final PageController _imagePageController = PageController();
  final ScrollController _pageScrollController = ScrollController();
  int _activeImageIndex = 0;
  int _heroAspectResolutionGeneration = 0;
  double _activeHeroFrameAspectRatio = _kTabletHeroSquareAspectRatio;
  List<ArchitectureGallerySlide> get _effectiveGallerySlides {
    if (_productGallerySlides.isNotEmpty) {
      return _productGallerySlides;
    }
    // Use passed gallery URLs for immediate multi-image display before async load
    if (w.galleryImageUrls.isNotEmpty) {
      return _slidesFromNavGalleryUrls(w);
    }
    final list = w.previewImageAssets;
    if (list != null && list.isNotEmpty) {
      return list
          .map((u) => ArchitectureGallerySlide(uri: u.trim()))
          .where((s) => s.uri.isNotEmpty)
          .toList(growable: false);
    }
    final url = w.previewImageUrl;
    if (url != null && url.trim().isNotEmpty) {
      final thumb = url.trim();
      final fb = w.fallbackImageUrl.trim();
      return [
        ArchitectureGallerySlide(
          uri: thumb,
          fallbackUri: fb.isNotEmpty ? fb : null,
        ),
      ];
    }
    final asset = w.previewImageAsset;
    if (asset != null && asset.trim().isNotEmpty) {
      return [ArchitectureGallerySlide(uri: asset.trim())];
    }
    return const [];
  }

  List<String> get _galleryImages =>
      _effectiveGallerySlides.map((s) => s.uri).toList(growable: false);

  bool _blurLayoutSlide(ArchitectureGallerySlide slide) {
    if (!slide.blurUntilPurchase) return false;
    final pid = w.productId?.trim() ?? '';
    // Gated layouts still blur without a linked product id (metadata-only browse).
    if (pid.isEmpty) return true;
    return !PurchasedAssetsStore.instance.ownsProduct(pid);
  }

  List<bool> _fullScreenGalleryBlurMask() => [
    for (final s in _effectiveGallerySlides) _blurLayoutSlide(s),
  ];

  void _onWishlistChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _carouselSubscription = _carouselProduct.stream.listen(_onCarouselProduct);
    DesignWishlist.instance.savedDesignsListenable.addListener(
      _onWishlistChanged,
    );
    PurchasedAssetsStore.instance.assetsListenable.addListener(
      _onPurchasedAssetsChanged,
    );
    Future.microtask(_parseRouteArguments);
  }

  void _onPurchasedAssetsChanged() {
    if (mounted) setState(() {});
  }

  String? get _architectureTerm2RemainingLabel {
    final pid = w.productId?.trim() ?? '';
    if (pid.isEmpty) return null;
    return purchasedAssetTerm2RemainingLabel(
      PurchasedAssetsStore.instance.metaFor(pid),
    );
  }

  bool _useAspectLockedHeroFrame(ResponsivePageData data) =>
      data.width >= _kTabletHeroMinWidth;

  double _heroCarouselLogicalHeight(ResponsivePageData data) {
    if (_useAspectLockedHeroFrame(data)) {
      return data.width / _activeHeroFrameAspectRatio;
    }
    return data.sy(_kHeroCarouselLogicalHeight).clamp(360.0, 500.0);
  }

  double _heroFrameAspectRatioForIntrinsic(double ratio) {
    if (!ratio.isFinite || ratio <= 0) {
      return _kTabletHeroSquareAspectRatio;
    }
    return ratio < 0.95
        ? _kTabletHeroPortraitAspectRatio
        : _kTabletHeroSquareAspectRatio;
  }

  void _resolveActiveHeroAspectRatio({int? centerIndex}) {
    if (_vm == null) return;
    final images = _galleryImages;
    if (images.isEmpty) {
      if (_activeHeroFrameAspectRatio != _kTabletHeroSquareAspectRatio) {
        setState(
          () => _activeHeroFrameAspectRatio = _kTabletHeroSquareAspectRatio,
        );
      }
      return;
    }
    final index = (centerIndex ?? _activeImageIndex).clamp(
      0,
      images.length - 1,
    );
    final slides = _effectiveGallerySlides;
    final slide = index < slides.length ? slides[index] : null;
    final fallbackUri = slide?.fallbackUri?.trim().isNotEmpty == true
        ? slide!.fallbackUri!.trim()
        : (index == 0 ? w.fallbackImageUrl.trim() : '');
    final generation = ++_heroAspectResolutionGeneration;
    unawaited(
      resolveInspirationPreviewAspectRatio(
            images[index],
            fallbackUri: fallbackUri,
          )
          .then((ratio) {
            if (!mounted || generation != _heroAspectResolutionGeneration) {
              return;
            }
            final frameRatio = _heroFrameAspectRatioForIntrinsic(ratio);
            if ((frameRatio - _activeHeroFrameAspectRatio).abs() < 0.001) {
              return;
            }
            setState(() => _activeHeroFrameAspectRatio = frameRatio);
          })
          .catchError((Object _) {}),
    );
  }

  /// Detail pages always prefer the original uploaded image.
  ({String displayUri, String fallbackUri}) _displayAndFallbackForProductImage({
    required String fullUri,
    required Map<String, dynamic> data,
    int index = 0,
  }) {
    final full = fullUri.trim();
    if (full.isEmpty) return (displayUri: '', fallbackUri: '');
    return (displayUri: full, fallbackUri: '');
  }

  ArchitectureGallerySlide _slideFromFullUri(
    String fullUri,
    Map<String, dynamic> data, {
    int index = 0,
    bool blurUntilPurchase = false,
  }) {
    final pair = _displayAndFallbackForProductImage(
      fullUri: fullUri,
      data: data,
      index: index,
    );
    return ArchitectureGallerySlide(
      uri: pair.displayUri,
      fallbackUri: pair.fallbackUri.isEmpty ? null : pair.fallbackUri,
      blurUntilPurchase: blurUntilPurchase,
    );
  }

  List<ArchitectureGallerySlide> _slidesFromNavGalleryUrls(
    _InspirationProductDetailsViewModel vm,
  ) {
    final out = <ArchitectureGallerySlide>[];
    final hasForwardedArchitectureMetadata =
        vm.architectureImageKinds.isNotEmpty ||
        vm.architectureLayoutLocked.isNotEmpty;
    for (var i = 0; i < vm.galleryImageUrls.length; i++) {
      final full = vm.galleryImageUrls[i].trim();
      if (full.isEmpty) continue;
      final kind = i < vm.architectureImageKinds.length
          ? vm.architectureImageKinds[i].trim().toLowerCase()
          : '';
      final locked = i < vm.architectureLayoutLocked.length
          ? vm.architectureLayoutLocked[i]
          : false;
      final blurUntilPurchase =
          kind == 'layout_plan' ||
          (kind.isEmpty && locked) ||
          (!hasForwardedArchitectureMetadata &&
              _isArchitecturePlotInspirationFlow &&
              i > 0);
      out.add(
        ArchitectureGallerySlide(
          uri: full,
          blurUntilPurchase: blurUntilPurchase,
        ),
      );
    }
    return out;
  }

  Future<void> _precacheGalleryImagesNow(
    Iterable<String> uris, {
    double logicalSize = _kHeroCarouselLogicalHeight,
  }) async {
    if (!mounted) return;
    await warmInspirationGalleryUris(
      context,
      uris,
      limit: _kPrecacheAllSlidesLimit,
      logicalTileSize: logicalSize,
    );
  }

  void _precacheAroundActiveImage({
    int? centerIndex,
    double logicalSize = _kHeroCarouselLogicalHeight,
  }) {
    final uris = _galleryImages;
    if (!mounted || uris.isEmpty) return;
    final index = (centerIndex ?? _activeImageIndex).clamp(0, uris.length - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        warmInspirationGalleryWindow(
          context,
          uris,
          centerIndex: index,
          ahead: 2,
          behind: 1,
          logicalTileSize: logicalSize,
        ),
      );
    });
  }

  void _parseRouteArguments() {
    if (!mounted) return;
    setState(() {
      _vm = _InspirationProductDetailsViewModel.parse(widget.routeArguments);
      _boardDesignSaved = _vm!.boardDesignInitiallySaved;
      _productGallerySlides = const [];
      _productListedPricePkr = null;
      final architect = _architectAttributionFromMap({
        ...w.sourcePayload,
        'architectUid': w.architectUid,
        'architectName': w.architectName,
        'hasArchitectTag': w.hasArchitectTag,
        'tags': w.technicalTags,
      });
      _architectUid = architect.uid;
      _architectName = architect.name;
      _hasArchitectTag = w.hasArchitectTag && architect.tagged;
    });
    _precacheAroundActiveImage();
    _resolveActiveHeroAspectRatio();
    if (widget.routeArguments['loadSharedProduct'] == true ||
        isCarouselThumbnailUri(w.previewImageUrl ?? '')) {
      unawaited(_carouselProduct.load(w.designId));
    } else {
      _loadMaterialPriceFromProduct();
    }
  }

  void _goToInspirationGallery(BuildContext context) {
    AppRouter.go(
      context,
      AppRouter.homeOwnerInspirationGallery,
      arguments: w.inspirationGalleryBackArguments.isNotEmpty
          ? w.inspirationGalleryBackArguments
          : null,
    );
  }

  void _handleBackNavigation(BuildContext context) {
    if (w.forceGalleryBackRoute) {
      _goToInspirationGallery(context);
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    _goToInspirationGallery(context);
  }

  void _openArPlacement(BuildContext context) {
    AppRouter.push(
      context,
      AppRouter.homeOwnerArPlacement,
      arguments: <String, dynamic>{
        ...widget.routeArguments,
        'title': w.title,
        'category': w.flowKind ?? 'inspiration',
        'flowLabel': w.flowLabel ?? 'Home design',
        'arModelUrl': w.arModelUrl,
        'previewImageUrl': w.previewImageUrl,
      },
    );
  }

  Future<void> _loadMaterialPriceFromProduct() async {
    try {
      final pid = await _resolveLinkedProductId();
      if (pid == null || pid.isEmpty) return;

      final data = await fetchInspirationProductDocumentData(
        pid,
      ).timeout(_kFirestoreProductFetchTimeout);
      if (!mounted || data == null) return;

      final price = _materialPriceFromProductDoc(data);
      final pillarUi = _pillarUiLabelFromProductTags(data['tags']);
      final listedPkr = _listedPricePkrFromProductData(data);
      final architect = _architectAttributionFromMap(data);

      final slides = _gallerySlidesResolvedFromProduct(data);

      if (slides.isNotEmpty && mounted) {
        await _precacheGalleryImagesNow(slides.take(3).map((s) => s.uri));
      }
      if (!mounted) return;

      setState(() {
        if (pillarUi != null) {
          _pillarUiLabelFromProduct = pillarUi;
        }
        if (listedPkr != null) {
          _productListedPricePkr = listedPkr;
        }
        if (price != null) {
          _materialPricePerSqft = price;
        }
        if (slides.isNotEmpty) {
          _productGallerySlides = slides;
        }
        if (architect.tagged) {
          _architectUid = architect.uid;
          _architectName = architect.name;
          _hasArchitectTag = true;
        }
      });
      _resolveActiveHeroAspectRatio();
    } catch (_) {
      /* ignore */
    } finally {
      if (mounted) {
        setState(() => _productPriceFetchComplete = true);
      }
    }
  }

  /// Ordered, de-duplicated URIs / data-URIs from a `products` document.
  List<String> _galleryUrlsFromProductDocument(Map<String, dynamic> data) {
    final out = <String>[];
    void addDistinct(String s) {
      final t = s.trim();
      if (t.isNotEmpty && !out.contains(t)) {
        out.add(t);
      }
    }

    final urls = data['imageUrls'];
    if (urls is List) {
      for (final e in urls) {
        addDistinct(e.toString());
      }
    }
    final codes = data['imageCodes'];
    if (codes is List) {
      for (final e in codes) {
        addDistinct(e.toString());
      }
    }
    final images = data['images'];
    if (images is List) {
      for (final item in images) {
        if (item is Map) {
          final m = Map<String, dynamic>.from(item);
          addDistinct((m['imageCode'] ?? m['url'] ?? '').toString());
        }
      }
    }

    final primary = resolveInspirationPrimaryImageUri(data)?.trim();
    if (out.isEmpty) {
      if (primary != null && primary.isNotEmpty) {
        out.add(primary);
      }
    } else {
      if (primary != null &&
          primary.isNotEmpty &&
          !out.contains(primary) &&
          !isInspirationResizedThumbnailUri(primary)) {
        out.insert(0, primary);
      }
    }

    return out;
  }

  /// Same ordering as admin [`metadata.architectureImageKinds`] (matches [imageUrls]).
  List<String> _architectureCanonicalUrlsFromProduct(
    Map<String, dynamic> data,
  ) {
    final urlsField = data['imageUrls'];
    if (urlsField is List && urlsField.isNotEmpty) {
      return [
        for (final e in urlsField) e.toString().trim(),
      ].where((u) => u.isNotEmpty).toList(growable: false);
    }
    final imagesList = data['images'];
    if (imagesList is List && imagesList.isNotEmpty) {
      final ordered = <String>[];
      for (final e in imagesList) {
        if (e is! Map) continue;
        final m = Map<String, dynamic>.from(e);
        final u = '${m['url'] ?? m['imageCode'] ?? ''}'.trim();
        if (u.isNotEmpty) ordered.add(u);
      }
      if (ordered.isNotEmpty) return ordered;
    }
    return const [];
  }

  bool _architectureLayoutBlurForRow({required String normalizedKind}) {
    if (normalizedKind != 'layout_plan') return false;
    return true;
  }

  List<ArchitectureGallerySlide>? _slidesFromArchitectureRootMetadata(
    Map<String, dynamic> data,
  ) {
    final kindsRaw = data['architectureImageKinds'];
    if (kindsRaw is! List || kindsRaw.isEmpty) return null;

    final urls = _architectureCanonicalUrlsFromProduct(data);
    if (urls.isEmpty) return null;

    final nKinds = kindsRaw.length;
    final pairCount = urls.length < nKinds ? urls.length : nKinds;

    final slides = <ArchitectureGallerySlide>[];
    for (var i = 0; i < pairCount; i++) {
      final kind = kindsRaw[i].toString().toLowerCase().trim();
      slides.add(
        _slideFromFullUri(
          urls[i],
          data,
          index: i,
          blurUntilPurchase: kind == 'layout_plan',
        ),
      );
    }
    for (var i = pairCount; i < urls.length; i++) {
      slides.add(
        _slideFromFullUri(urls[i], data, index: i, blurUntilPurchase: i > 0),
      );
    }

    return slides.isEmpty ? null : slides;
  }

  /// Architecture uploads store `architectureImageKind` + `lockedUntilPurchase` per row;
  /// falls back to flattened gallery URLs for legacy products.
  List<ArchitectureGallerySlide> _gallerySlidesResolvedFromProduct(
    Map<String, dynamic> data,
  ) {
    final cid = (data['categoryId'] ?? '').toString().trim().toLowerCase();
    final imagesRaw = data['images'];
    if (cid == 'architecture' && imagesRaw is List && imagesRaw.isNotEmpty) {
      var hasKinds = false;
      for (final e in imagesRaw) {
        if (e is! Map) continue;
        final m = Map<String, dynamic>.from(e);
        if ((m['architectureImageKind'] ?? '').toString().trim().isNotEmpty) {
          hasKinds = true;
          break;
        }
      }
      if (hasKinds) {
        final out = <ArchitectureGallerySlide>[];
        for (var i = 0; i < imagesRaw.length; i++) {
          final e = imagesRaw[i];
          if (e is! Map) continue;
          final m = Map<String, dynamic>.from(e);
          final fullUri = '${m['url'] ?? m['imageCode'] ?? ''}'.trim();
          if (fullUri.isEmpty) continue;
          final kind = (m['architectureImageKind'] ?? '')
              .toString()
              .toLowerCase()
              .trim();
          final blur = _architectureLayoutBlurForRow(normalizedKind: kind);
          out.add(
            _slideFromFullUri(fullUri, data, index: i, blurUntilPurchase: blur),
          );
        }
        if (out.isNotEmpty) return out;
      }
    }

    if (cid == 'architecture') {
      final fromRoot = _slidesFromArchitectureRootMetadata(data);
      if (fromRoot != null && fromRoot.isNotEmpty) {
        return fromRoot;
      }
    }

    final flat = _galleryUrlsFromProductDocument(data);
    return [
      for (var i = 0; i < flat.length; i++)
        _slideFromFullUri(
          flat[i],
          data,
          index: i,
          blurUntilPurchase: cid == 'architecture' && i > 0,
        ),
    ];
  }

  @override
  void dispose() {
    unawaited(_carouselSubscription?.cancel());
    unawaited(_carouselProduct.close());
    DesignWishlist.instance.savedDesignsListenable.removeListener(
      _onWishlistChanged,
    );
    PurchasedAssetsStore.instance.assetsListenable.removeListener(
      _onPurchasedAssetsChanged,
    );
    _imagePageController.dispose();
    _pageScrollController.dispose();
    super.dispose();
  }

  /// Stores the chosen inspiration image on the active window row for the summary.
  List<dynamic>? _windowEstimatesWithInspirationSelection() {
    final raw = w.windowEstimates;
    if (raw == null || raw.isEmpty) return raw;
    final n = raw.length;
    final idx = w.selectedWindowIndexForGallery.clamp(0, n - 1);
    final list = List<dynamic>.from(raw);
    final entry = list[idx];
    if (entry is! Map) return raw;
    final m = Map<String, dynamic>.from(entry);
    final url = (w.previewImageUrl ?? '').trim();
    if (url.isNotEmpty) {
      m['preview_image_url'] = url;
    }
    final workingDrawingUrl = _workingDrawingUrlFromSourcePayload();
    if (workingDrawingUrl.isNotEmpty) {
      m['working_drawing_url'] = workingDrawingUrl;
    }
    m['inspiration_design_title'] = w.title;
    m['inspiration_design_id'] = w.designId;
    final pid = w.productId?.trim() ?? '';
    if (pid.isNotEmpty) {
      m['inspiration_product_id'] = pid;
    }
    list[idx] = m;
    return list;
  }

  List<Map<String, dynamic>> _galleryFirstWindowEstimates() {
    final row = Map<String, dynamic>.from(defaultEmptyWindowEstimateRow());
    final windowTypeId = WindowProductTagDefaults.windowTypeId(
      technicalTags: w.technicalTags,
      displayTags: w.displayTags,
      title: w.title,
      description: w.description,
    );
    final panelCount = WindowProductTagDefaults.panelCount(
      w.technicalTags,
      windowTypeId,
    );
    final hasGeorgianBar = WindowProductTagDefaults.hasGeorgianBar(
      technicalTags: w.technicalTags,
      displayTags: w.displayTags,
    );
    final georgianBarDesignIndex =
        WindowProductTagDefaults.georgianBarDesignIndex(w.technicalTags);
    final hasMesh = WindowProductTagDefaults.hasMesh(
      technicalTags: w.technicalTags,
      displayTags: w.displayTags,
    );
    final glazingIndex = WindowProductTagDefaults.glazingIndex(
      technicalTags: w.technicalTags,
      displayTags: w.displayTags,
      title: w.title,
      description: w.description,
    );
    if (windowTypeId.isNotEmpty) row['window_type_id'] = windowTypeId;
    row['window_panel_count'] = panelCount;
    row['has_mesh'] = windowTypeId == 'fixed_window' ? false : hasMesh;
    row['glazing_index'] = glazingIndex;
    row['is_georgian_bar_enabled'] = hasGeorgianBar;
    row['georgian_bar_design_index'] = hasGeorgianBar
        ? (georgianBarDesignIndex ?? 0)
        : null;
    row['window_name'] = 'Window 1';
    final url = (w.previewImageUrl ?? '').trim();
    if (url.isNotEmpty) row['preview_image_url'] = url;
    final workingDrawingUrl = _workingDrawingUrlFromSourcePayload();
    if (workingDrawingUrl.isNotEmpty) {
      row['working_drawing_url'] = workingDrawingUrl;
    }
    row['inspiration_design_title'] = w.title;
    row['inspiration_design_id'] = w.designId;
    final pid = w.productId?.trim() ?? '';
    if (pid.isNotEmpty) row['inspiration_product_id'] = pid;
    normalizeWindowEstimateGeorgianFields(row);
    return [row];
  }

  String _workingDrawingUrlFromSourcePayload() {
    for (final key in const <String>[
      'workingDrawingUrl',
      'working_drawing_url',
      'technicalDrawingUrl',
      'technical_drawing_url',
    ]) {
      final value = (w.sourcePayload[key] ?? '').toString().trim();
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  void _openFullScreenGallery() {
    HomeOwnerFullScreenImageGallery.open(
      context,
      images: _galleryImages,
      initialIndex: _activeImageIndex,
      title: w.title,
      blurredSlideMask: _fullScreenGalleryBlurMask(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final allowNativePop = _vm == null || !w.forceGalleryBackRoute;
    return PopScope(
      canPop: allowNativePop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _vm == null || !w.forceGalleryBackRoute) return;
        _goToInspirationGallery(context);
      },
      child: ResponsivePage(
        designWidth: _kInspProductDetailsDesignW,
        designHeight: _kInspProductDetailsDesignH,
        opaqueScaffoldBackground: true,
        backgroundColor: isDark
            ? AppColors.darkBackground
            : const Color(0xFFF0F5F3),
        statusBarForegroundColor: Colors.white,
        builder: (context, data) {
          if (_vm == null) {
            return Scaffold(
              backgroundColor: isDark
                  ? AppColors.darkBackground
                  : const Color(0xFFF0F5F3),
              body: Center(
                child: const CircularProgressIndicator(
                  color: Color(0xFF4B8F6F),
                ),
              ),
            );
          }
          final showPayRemainingActionSection =
              w.hideActionButtons && _architectureTerm2RemainingLabel != null;

          final showActionSection = w.boardDesignMode || !w.hideActionButtons;
          final showBottomActionBar =
              showActionSection || showPayRemainingActionSection;

          /// Clearance stacked above system home indicator — always reserve even when the
          /// product action card is hidden, or the layout thinks the viewport is huge.
          final stackedBottomInset =
              data.homeOwnerShellNavOverlayHeight(context) + data.sy(8);

          final bottomActionReserve = showBottomActionBar
              ? data.sy(10) + stackedBottomInset
              : 0.0;

          final gapBetweenContainers = data.sy(24);

          final responsiveNavSpacer = data.height * 0.2;
          final useTabletShowcaseLayout =
              data.width >= 900 && data.width > (data.height * 1.05);
          final mobileFixedPanelBottomReserve =
              bottomActionReserve + data.sy(8);
          final bottomActionWidth = useTabletShowcaseLayout
              ? homeOwnerConstrainedContentWidth(
                  data,
                  tabletWidthFactor: 0.82,
                  maxWidth: 920,
                )
              : data.width - (data.sx(20).clamp(16.0, 32.0) * 2);
          return Stack(
            fit: StackFit.expand,
            children: [
              if (useTabletShowcaseLayout)
                Padding(
                  padding: EdgeInsets.only(
                    bottom:
                        bottomActionReserve +
                        gapBetweenContainers +
                        responsiveNavSpacer,
                  ),
                  child: _buildTabletShowcaseLayout(context, data),
                )
              else
                Positioned.fill(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: mobileFixedPanelBottomReserve,
                    ),
                    child: Column(
                      children: [
                        _buildHero(context, data),
                        _buildDetailsCard(context, data),
                        SizedBox(height: data.sy(18)),
                      ],
                    ),
                  ),
                ),
              if (showBottomActionBar)
                Positioned(
                  left: (data.width - bottomActionWidth) / 2,
                  bottom: 0,
                  child: _buildBottomActionNavBar(
                    context,
                    data,
                    width: bottomActionWidth,
                    primaryCtaLabel: showPayRemainingActionSection
                        ? 'Pay Remaining'
                        : null,
                    onPrimaryCta: showPayRemainingActionSection
                        ? () => _handlePayRemaining(context)
                        : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabletShowcaseLayout(
    BuildContext context,
    ResponsivePageData data,
  ) {
    final contentWidth = homeOwnerConstrainedContentWidth(
      data,
      tabletWidthFactor: 0.78,
      maxWidth: 900,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        data.sx(22),
        data.topOffset + data.sy(18),
        data.sx(22),
        0,
      ),
      child: Center(
        child: SizedBox(
          width: contentWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeOwnerBackTitleHeaderRow(
                data: data,
                title: '',
                foregroundColor: const Color(0xFF22141E),
                onBack: () => _handleBackNavigation(context),
              ),
              SizedBox(height: data.sy(18)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 13,
                    child: _buildTabletGalleryPanel(context, data),
                  ),
                  SizedBox(width: data.sx(18)),
                  Expanded(
                    flex: 8,
                    child: _buildDetailsCard(
                      context,
                      data,
                      useTabletShowcaseSpacing: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHero(BuildContext context, ResponsivePageData data) {
    final carouselLogicalH = _heroCarouselLogicalHeight(data);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      height: carouselLogicalH,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(data.sr(10)),
            ),
            child: GestureDetector(
              onTap: _openFullScreenGallery,
              child: PageView.builder(
                controller: _imagePageController,
                itemCount: _galleryImages.isNotEmpty
                    ? _galleryImages.length
                    : 1,
                onPageChanged: (index) {
                  setState(() {
                    _activeImageIndex = index;
                  });
                  _precacheAroundActiveImage(
                    centerIndex: index,
                    logicalSize: carouselLogicalH,
                  );
                  _resolveActiveHeroAspectRatio(centerIndex: index);
                },
                itemBuilder: (context, index) {
                  if (_galleryImages.isEmpty) {
                    return const ColoredBox(color: Color(0xFFE5E7EB));
                  }
                  final slides = _effectiveGallerySlides;
                  final slide = index < slides.length ? slides[index] : null;
                  final memPx =
                      (carouselLogicalH *
                              MediaQuery.devicePixelRatioOf(context))
                          .round();
                  final slideFallback = slide?.fallbackUri?.trim() ?? '';
                  Widget tile = ColoredBox(
                    color: isDark
                        ? AppColors.darkSurface
                        : const Color(0xFFF0F5F3),
                    child: Center(
                      child: HomeOwnerSummaryImageTile(
                        uri: _galleryImages[index],
                        fallbackUri: slideFallback.isNotEmpty
                            ? slideFallback
                            : (index == 0 && w.fallbackImageUrl.isNotEmpty
                                  ? w.fallbackImageUrl
                                  : null),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        memCacheWidth: memPx,
                        memCacheHeight: memPx,
                        fallbackAsset: 'assets/images/placeholder_image.png',
                      ),
                    ),
                  );
                  if (slide != null && _blurLayoutSlide(slide)) {
                    tile = Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: ImageFiltered(
                            imageFilter: ImageFilter.blur(
                              sigmaX: 22,
                              sigmaY: 22,
                            ),
                            child: tile,
                          ),
                        ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_rounded,
                                color: Colors.white.withValues(alpha: 0.95),
                                size: data.sr(40).clamp(32.0, 44.0),
                              ),
                              SizedBox(height: data.sy(8)),
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: data.sx(24),
                                ),
                                child: Text(
                                  'Purchased layouts unlock here after checkout payment confirmation.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.95),
                                    fontSize: data.sp(13).clamp(12.0, 14.0),
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                    shadows: const [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  return tile;
                },
              ),
            ),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            right: 0,
            child: Center(
              child: SizedBox(
                width: 120,
                height: 120,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 0.15,
                    child: Image.asset(
                      'assets/images/home_owner_pdf_watermark.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xD9000000), Color(0x00000000)],
                  stops: [0.0, 0.35],
                ),
              ),
            ),
          ),
          Positioned(
            top: data.sy(59),
            left: homeOwnerTabletInset(data),
            right: homeOwnerTabletInset(data),
            child: HomeOwnerBackTitleHeaderRow(
              data: data,
              title: '',
              foregroundColor: Colors.white,
              onBack: () => _handleBackNavigation(context),
            ),
          ),
          if (_galleryImages.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: data.sy(8).clamp(6.0, 10.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_galleryImages.length, (index) {
                  final active = index == _activeImageIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: EdgeInsets.symmetric(horizontal: data.sx(2)),
                    width: active ? data.sx(16).clamp(12.0, 16.0) : data.sx(6),
                    height: data.sy(6),
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.white
                          : Color.fromRGBO(255, 255, 255, 0.5),
                      borderRadius: BorderRadius.circular(data.sr(6)),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(
    BuildContext context,
    ResponsivePageData data, {
    bool useTabletShowcaseSpacing = false,
    bool fillAvailableHeight = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final desc = w.description.trim();
    final hasDesc = desc.isNotEmpty;
    final textStyle = TextStyle(
      color: hasDesc
          ? (isDark ? AppColors.darkText : const Color(0xFF22141E))
          : (isDark ? AppColors.darkMutedText : const Color(0xFF9CA3AF)),
      fontSize: data.sp(14).clamp(12.0, 14.0),
      height: 1.4,
      fontWeight: FontWeight.w500,
    );
    final descriptionText = hasDesc
        ? desc
        : _carouselState.loading
        ? 'Loading product details...'
        : _carouselState.failed
        ? 'Unable to load product details'
        : 'No details';

    final card = Container(
      width: double.infinity,
      height: fillAvailableHeight ? double.infinity : null,
      margin: EdgeInsets.only(
        top: useTabletShowcaseSpacing ? 0 : data.sy(6).clamp(2.0, 8.0),
      ),
      padding: EdgeInsets.fromLTRB(
        useTabletShowcaseSpacing
            ? data.sx(18).clamp(16.0, 24.0)
            : homeOwnerTabletInset(data),
        useTabletShowcaseSpacing ? data.sy(18) : data.sy(20),
        useTabletShowcaseSpacing
            ? data.sx(18).clamp(16.0, 24.0)
            : homeOwnerTabletInset(data),
        useTabletShowcaseSpacing ? data.sy(18) : data.sy(16),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(18)),
        boxShadow: useTabletShowcaseSpacing
            ? AppColors.summaryPrimaryCardShadow
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: fillAvailableHeight ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  w.title,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF22141E),
                    fontSize: useTabletShowcaseSpacing
                        ? data.sp(23).clamp(20.0, 28.0)
                        : data.sp(20).clamp(16.0, 20.0),
                    fontWeight: FontWeight.w700,
                    height: useTabletShowcaseSpacing ? 1.08 : null,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Share product in chat',
                icon: const Icon(Icons.share_outlined, size: 20),
                onPressed: _carouselState.loading || _carouselState.failed
                    ? null
                    : () {
                        if (!LocalStorageService.instance.isLoggedIn) {
                          GoRouter.of(
                            context,
                          ).go(HomeownerShellRouteNames.profile);
                          return;
                        }
                        showProductShareSheet(
                          context,
                          SharedProduct(
                            id: w.productId ?? '',
                            designId: w.designId,
                            title: w.title,
                            description: w.description,
                            imageUrl: w.previewImageUrl ?? '',
                          ),
                        );
                      },
              ),
              InkWell(
                onTap: () {
                  if (_carouselState.loading || _carouselState.failed) return;
                  if (w.boardDesignMode) {
                    _toggleBoardDesign();
                    return;
                  }
                  if (!LocalStorageService.instance.isLoggedIn) {
                    GoRouter.of(context).go(HomeownerShellRouteNames.profile);
                    return;
                  }
                  setState(() {
                    HomeownerInspirationFeatureAccess.toggleWishlist(
                      designId: w.designId,
                      title: w.title,
                      previewImageUrl: (w.previewImageUrl ?? '').trim(),
                      productId: w.productId?.trim().isEmpty ?? true
                          ? null
                          : w.productId?.trim(),
                    );
                  });
                },
                child: Icon(
                  (w.boardDesignMode
                          ? _boardDesignSaved
                          : DesignWishlist.instance.isSaved(w.designId))
                      ? Icons.favorite
                      : Icons.favorite_border_rounded,
                  color:
                      (w.boardDesignMode
                          ? _boardDesignSaved
                          : DesignWishlist.instance.isSaved(w.designId))
                      ? const Color(0xFFE74C5B)
                      : (isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFFD7D7D7)),
                  size: data.sr(24),
                ),
              ),
            ],
          ),
          if (_architectureTerm2RemainingLabel != null) ...[
            SizedBox(height: data.sy(6)),
            Text(
              _architectureTerm2RemainingLabel!,
              style: TextStyle(
                color: AppColors.primaryGrStart,
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ],
          if (_isArchitecturePlotInspirationFlow)
            _buildArchitecturePriceRow(data),
          if (_carouselState.failed)
            TextButton.icon(
              onPressed: () => _carouselProduct.load(
                widget.routeArguments['designId'].toString(),
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          SizedBox(height: data.sy(20).clamp(16.0, 22.0)),
          if (fillAvailableHeight)
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: RichText(
                  text: _buildDescriptionTextSpan(descriptionText, textStyle),
                ),
              ),
            )
          else
            RichText(
              text: _buildDescriptionTextSpan(descriptionText, textStyle),
            ),
        ],
      ),
    );
    if (!fillAvailableHeight) {
      return card;
    }
    return SizedBox.expand(child: card);
  }

  TextSpan _buildDescriptionTextSpan(String text, TextStyle textStyle) {
    final html = w.descriptionHtml.trim();
    final source = html.isEmpty ? text.replaceAll('\n', '<br>') : html;

    final headingStyle = _descriptionHeadingStyle(textStyle);
    final boldStyle = textStyle.copyWith(fontWeight: FontWeight.w800);
    final italicStyle = textStyle.copyWith(fontStyle: FontStyle.italic);
    final underlineStyle = textStyle.copyWith(
      decoration: TextDecoration.underline,
    );
    final children = <TextSpan>[];
    var isHeading = false;
    var isBold = false;
    var isItalic = false;
    var isUnderline = false;

    void addLineBreak({bool doubleBreak = false}) {
      if (children.isEmpty) return;
      final last = children.last.text ?? '';
      if (last.endsWith('\n\n')) return;
      if (last.endsWith('\n') && !doubleBreak) return;
      children.add(
        TextSpan(text: doubleBreak ? '\n\n' : '\n', style: textStyle),
      );
    }

    TextStyle activeStyle() {
      if (isHeading) return headingStyle;
      if (isBold) return boldStyle;
      if (isItalic) return italicStyle;
      if (isUnderline) return underlineStyle;
      return textStyle;
    }

    void addTextWithMarkdown(String value) {
      final markdownHeading = RegExp(
        r'^\s{0,3}#{1,6}\s+(.+?)\s*#*\s*$',
      ).firstMatch(value);
      if (markdownHeading != null) {
        children.add(
          TextSpan(text: markdownHeading.group(1), style: headingStyle),
        );
        return;
      }

      final boldPattern = RegExp(r'(\*\*|__)(.+?)\1');
      final matches = boldPattern.allMatches(value).toList(growable: false);
      if (matches.isEmpty) {
        children.add(TextSpan(text: value, style: activeStyle()));
        return;
      }

      final isStandaloneBoldHeading =
          matches.length == 1 &&
          value.substring(0, matches.first.start).trim().isEmpty &&
          value.substring(matches.first.end).trim().isEmpty &&
          isInspirationDescriptionSectionLabel(matches.first.group(2) ?? '');
      var cursor = 0;
      for (final match in matches) {
        if (match.start > cursor) {
          children.add(
            TextSpan(
              text: value.substring(cursor, match.start),
              style: activeStyle(),
            ),
          );
        }
        children.add(
          TextSpan(
            text: match.group(2),
            style: isStandaloneBoldHeading ? headingStyle : boldStyle,
          ),
        );
        cursor = match.end;
      }
      if (cursor < value.length) {
        children.add(
          TextSpan(text: value.substring(cursor), style: activeStyle()),
        );
      }
    }

    for (final match in RegExp(r'<[^>]+>|[^<]+').allMatches(source)) {
      final token = match.group(0) ?? '';
      if (token.startsWith('<')) {
        final tagMatch = RegExp(
          r'^<\s*(/?)\s*([a-z][a-z0-9-]*)',
          caseSensitive: false,
        ).firstMatch(token);
        if (tagMatch == null) continue;
        final raw = tagMatch.group(2)!.toLowerCase();
        final closing = tagMatch.group(1)!.isNotEmpty;
        if (raw == 'h' || RegExp(r'^h[1-6]$').hasMatch(raw)) {
          if (closing) {
            isHeading = false;
            addLineBreak(doubleBreak: true);
          } else {
            addLineBreak(doubleBreak: true);
            isHeading = true;
          }
        } else if (raw == 'p') {
          if (!closing) {
            isHeading = false;
            isBold = false;
            isItalic = false;
            isUnderline = false;
          } else {
            addLineBreak(doubleBreak: true);
          }
        } else if (raw == 'br') {
          addLineBreak();
        } else if (raw == 'strong' || raw == 'b') {
          isBold = !closing;
        } else if (raw == 'em' || raw == 'i') {
          isItalic = !closing;
        } else if (raw == 'u') {
          isUnderline = !closing;
        } else if (raw == 'li') {
          if (!closing) {
            isHeading = false;
            addLineBreak();
            children.add(TextSpan(text: '• ', style: textStyle));
          } else {
            addLineBreak();
          }
        } else if (raw == 'ul' || raw == 'ol') {
          if (closing) addLineBreak(doubleBreak: true);
        }
        continue;
      }

      final value = _decodeDescriptionHtmlText(
        token,
      ).replaceAll(RegExp(r'\s+'), ' ');
      if (value.trim().isNotEmpty) {
        addTextWithMarkdown(value);
      }
    }
    if (children.isEmpty) {
      return TextSpan(style: textStyle);
    }
    return TextSpan(style: textStyle, children: _trimTrailingBreaks(children));
  }

  TextStyle _descriptionHeadingStyle(TextStyle textStyle) {
    return textStyle.copyWith(
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkText
          : const Color(0xFF22141E),
      fontWeight: FontWeight.w800,
    );
  }

  List<TextSpan> _trimTrailingBreaks(List<TextSpan> spans) {
    final next = [...spans];
    while (next.isNotEmpty && (next.last.text ?? '').trim().isEmpty) {
      next.removeLast();
    }
    return next;
  }

  Widget _buildTabletGalleryPanel(
    BuildContext context,
    ResponsivePageData data,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stageHeight = ((data.width * 0.5) / _activeHeroFrameAspectRatio)
        .clamp(420.0, 720.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: stageHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(data.sr(18)),
            boxShadow: AppColors.summaryPrimaryCardShadow,
          ),
          padding: EdgeInsets.all(data.sr(12)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(14)),
            child: GestureDetector(
              onTap: _openFullScreenGallery,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: isDark
                        ? AppColors.darkSurface
                        : const Color(0xFFF0F5F3),
                    child: PageView.builder(
                      controller: _imagePageController,
                      itemCount: _galleryImages.isNotEmpty
                          ? _galleryImages.length
                          : 1,
                      onPageChanged: (index) {
                        setState(() {
                          _activeImageIndex = index;
                        });
                        _precacheAroundActiveImage(
                          centerIndex: index,
                          logicalSize: stageHeight,
                        );
                        _resolveActiveHeroAspectRatio(centerIndex: index);
                      },
                      itemBuilder: (context, index) {
                        if (_galleryImages.isEmpty) {
                          return const ColoredBox(color: Color(0xFFE5E7EB));
                        }
                        final slides = _effectiveGallerySlides;
                        final slide = index < slides.length
                            ? slides[index]
                            : null;
                        final memPx =
                            (stageHeight *
                                    MediaQuery.devicePixelRatioOf(context))
                                .round();
                        final slideFallback = slide?.fallbackUri?.trim() ?? '';
                        Widget tile = HomeOwnerSummaryImageTile(
                          uri: _galleryImages[index],
                          fallbackUri: slideFallback.isNotEmpty
                              ? slideFallback
                              : (index == 0 && w.fallbackImageUrl.isNotEmpty
                                    ? w.fallbackImageUrl
                                    : null),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          memCacheWidth: memPx,
                          memCacheHeight: memPx,
                          fallbackAsset: 'assets/images/placeholder_image.png',
                        );
                        if (slide != null && _blurLayoutSlide(slide)) {
                          tile = Stack(
                            fit: StackFit.expand,
                            children: [
                              Positioned.fill(
                                child: ImageFiltered(
                                  imageFilter: ImageFilter.blur(
                                    sigmaX: 22,
                                    sigmaY: 22,
                                  ),
                                  child: tile,
                                ),
                              ),
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.lock_rounded,
                                      color: Colors.white.withValues(
                                        alpha: 0.95,
                                      ),
                                      size: data.sr(40).clamp(32.0, 44.0),
                                    ),
                                    SizedBox(height: data.sy(8)),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: data.sx(24),
                                      ),
                                      child: Text(
                                        'Purchased layouts unlock here after checkout payment confirmation.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.95,
                                          ),
                                          fontSize: data
                                              .sp(13)
                                              .clamp(12.0, 14.0),
                                          fontWeight: FontWeight.w600,
                                          height: 1.35,
                                          shadows: const [
                                            Shadow(
                                              color: Colors.black54,
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }
                        return tile;
                      },
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: 120,
                      height: 120,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: 0.12,
                          child: Image.asset(
                            'assets/images/home_owner_pdf_watermark.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_galleryImages.length > 1) ...[
          SizedBox(height: data.sy(12)),
          SizedBox(
            height: data.sy(82).clamp(68.0, 90.0),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _galleryImages.length,
              separatorBuilder: (_, _) => SizedBox(width: data.sx(8)),
              itemBuilder: (context, index) {
                final active = index == _activeImageIndex;
                final slides = _effectiveGallerySlides;
                final slide = index < slides.length ? slides[index] : null;
                final slideFallback = slide?.fallbackUri?.trim() ?? '';
                return GestureDetector(
                  onTap: () {
                    _imagePageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: data.sx(72).clamp(66.0, 86.0),
                    padding: EdgeInsets.all(active ? 3 : 0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(data.sr(14)),
                      border: Border.all(
                        color: active
                            ? const Color(0xFF4B8F6F)
                            : const Color(0xFFDCE5E0),
                        width: active ? 2 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(data.sr(11)),
                      child: HomeOwnerSummaryImageTile(
                        uri: _galleryImages[index],
                        fallbackUri: slideFallback.isNotEmpty
                            ? slideFallback
                            : (index == 0 && w.fallbackImageUrl.isNotEmpty
                                  ? w.fallbackImageUrl
                                  : null),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        fallbackAsset: 'assets/images/placeholder_image.png',
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  static const _brandLogoSvgAsset = 'assets/images/Asset_1.svg';

  /// [Asset_1.png] in-repo is a solid white bitmap (invisible on the chip). This
  /// backup has the real green mark until a proper `Asset_1.png` export exists.
  static const _brandLogoPngAsset = 'assets/images/Asset_1_94px_backup.png';

  /// Uses a PNG with real artwork; [Asset_1.svg] is a white rect only—SVG fallback
  /// is tinted green so something shows if the raster is missing.
  Widget _buildBrandLogoInCircle(ResponsivePageData data) {
    final size = data.sr(40).clamp(36.0, 44.0);
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFE8EEEC),
        alignment: Alignment.center,
        child: Padding(
          padding: EdgeInsets.all(data.sr(6)),
          child: Image.asset(
            _brandLogoPngAsset,
            fit: BoxFit.contain,
            alignment: Alignment.center,
            filterQuality: FilterQuality.high,
            errorBuilder: (context, error, stackTrace) {
              return SvgPicture.asset(
                _brandLogoSvgAsset,
                fit: BoxFit.contain,
                alignment: Alignment.center,
                allowDrawingOutsideViewBox: true,
                colorFilter: const ColorFilter.mode(
                  AppColors.primaryGrStart,
                  BlendMode.srcIn,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildArchitectAvatar(ResponsivePageData data) {
    final size = data.sr(40).clamp(36.0, 44.0);
    return Semantics(
      button: true,
      label: 'Open ${_architectName ?? 'architect'} profile',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _openArchitectProfile,
        child: CircleAvatar(
          radius: size / 2,
          backgroundColor: const Color(0xFFE8EEEC),
          child: Icon(
            Icons.architecture_rounded,
            color: AppColors.primaryGrStart,
            size: data.sr(22),
          ),
        ),
      ),
    );
  }

  void _openArchitectProfile() {
    final uid = _architectUid?.trim() ?? '';
    if (uid.isEmpty) return;
    AppRouter.go(
      context,
      AppRouter.homeOwnerArchitectProfile,
      arguments: {
        'architectUid': uid,
        'architectName': _architectName ?? 'Architect',
      },
    );
  }

  /// Architecture → Inspiration gallery from plot picker ([exteriorPlot] / custom sizes).
  bool get _isArchitecturePlotInspirationFlow =>
      w.flowKind == 'exteriorPlot' || w.flowKind == 'exteriorPlotAll';

  int? _architectureListedPriceAmountPkr() {
    final pkr = _architectureCartUnitPricePkr();
    if (pkr > 0) return pkr;
    if (_productPriceFetchComplete) return 0;
    return null;
  }

  Widget _buildArchitecturePriceRow(ResponsivePageData data) {
    final amountPkr = _architectureListedPriceAmountPkr();
    if (amountPkr == null) {
      return Padding(
        padding: EdgeInsets.only(top: data.sy(8)),
        child: Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            height: data.sy(22),
            width: data.sy(22),
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primaryGrStart,
            ),
          ),
        ),
      );
    }

    if (amountPkr == 0) {
      return Padding(
        padding: EdgeInsets.only(top: data.sy(8)),
        child: Align(
          alignment: Alignment.centerRight,
          child: Text(
            'Free',
            style: TextStyle(
              color: const Color(0xFF9CA3AF),
              fontSize: data.sp(18).clamp(16.0, 18.0),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    final pkrSize = data.sp(11).clamp(10.0, 12.0);
    final amountSize = data.sp(22).clamp(18.0, 22.0);
    return Padding(
      padding: EdgeInsets.only(top: data.sy(8)),
      child: Align(
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: data.sy(2)),
              child: Text(
                'PKR',
                style: TextStyle(
                  color: AppColors.primaryGrStart,
                  fontSize: pkrSize,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            SizedBox(width: data.sx(4)),
            Text(
              _pkrFormatter.format(amountPkr),
              style: TextStyle(
                color: AppColors.primaryGrStart,
                fontSize: amountSize,
                fontWeight: FontWeight.w700,
                height: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _stickyPrimaryCtaLabel() {
    if (w.boardDesignMode) {
      return _boardDesignSaved ? 'Saved in your board' : 'Save in your board';
    }
    if (_hasArchitectTag) return 'Send inquiry';
    return _isArchitecturePlotInspirationFlow ? 'Add to Cart' : 'Select Design';
  }

  void _onStickyPrimaryCta(BuildContext context) {
    if (w.boardDesignMode) {
      if (!_boardDesignSaved) _toggleBoardDesign();
      return;
    }
    if (_hasArchitectTag) {
      _openArchitectProfile();
      return;
    }
    if (_isArchitecturePlotInspirationFlow) {
      _handleAddArchitectureToCart(context);
      return;
    }
    _handleSelectDesignTap(context);
  }

  Map<String, dynamic> _boardDesignPayload() => <String, dynamic>{
    'designId': w.designId,
    'title': w.title,
    'previewImageUrl': (w.previewImageUrl ?? '').trim(),
    if (w.productId?.trim().isNotEmpty == true)
      'productId': w.productId!.trim(),
    'routeArguments': <String, dynamic>{
      'designId': w.designId,
      'title': w.title,
      if (w.productId?.trim().isNotEmpty == true)
        'productId': w.productId!.trim(),
      'previewImageAsset': w.previewImageAsset,
      'previewImageUrl': w.previewImageUrl,
      'previewImageAssets': w.previewImageAssets,
      'fallbackImageUrl': w.fallbackImageUrl,
      'galleryImageUrls': w.galleryImageUrls,
      'architectureImageKinds': w.architectureImageKinds,
      'architectureLayoutLocked': w.architectureLayoutLocked,
      'description': w.description,
      'descriptionHtml': w.descriptionHtml,
      'displayTags': w.displayTags,
      'technicalTags': w.technicalTags,
      'flowKind': w.flowKind,
      'flowLabel': w.flowLabel,
      'railingsGrillsLine': w.railingsGrillsLine,
      'ceilingRoomId': w.ceilingRoomId,
      'hideProductActions': false,
    },
  };

  void _toggleBoardDesign() {
    final callback = w.onBoardDesignToggle;
    if (callback == null) return;
    callback(_boardDesignPayload());
    setState(() => _boardDesignSaved = !_boardDesignSaved);
  }

  int _architectureCartUnitPricePkr() {
    final listed = _productListedPricePkr;
    if (listed != null && listed > 0) return listed;
    final sq = _materialPricePerSqft;
    if (sq != null && sq > 0) return sq.round();
    return 0;
  }

  int _payRemainingUnitPricePkr() {
    final pid = (w.productId ?? '').trim();
    if (pid.isNotEmpty) {
      final meta = PurchasedAssetsStore.instance.metaFor(pid);
      final fromMeta = meta?.architectureFullPricePkr ?? meta?.unitPricePkr;
      if (fromMeta != null && fromMeta > 0) return fromMeta;
    }
    return _architectureCartUnitPricePkr();
  }

  void _handlePayRemaining(BuildContext context) {
    final pid = (w.productId ?? '').trim();
    final fallback = w.designId.trim();
    final id = pid.isNotEmpty ? pid : fallback;
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to start checkout for this asset.'),
        ),
      );
      return;
    }
    final unitPricePkr = _payRemainingUnitPricePkr();
    if (unitPricePkr <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Price is still loading. Please try again in a moment.',
          ),
        ),
      );
      return;
    }
    CartStore.instance.add(
      CartItem(
        id: id,
        title: w.title.trim().isEmpty ? 'Architecture design' : w.title.trim(),
        subtitle: _architectureCartSubtitle(),
        unitPricePkr: unitPricePkr,
        quantity: 1,
        previewImageUrl: (w.previewImageUrl ?? '').trim().isEmpty
            ? null
            : w.previewImageUrl!.trim(),
        categoryId: 'architecture',
      ),
    );
    AppRouter.push(
      context,
      AppRouter.homeOwnerCheckout,
      arguments: const <String, dynamic>{'architecturePaymentTermIndex': 2},
    );
  }

  String _architectureCartSubtitle() {
    final parts = <String>['Architecture'];
    final label = (w.flowLabel ?? '').trim();
    if (label.isNotEmpty) parts.add(label);
    for (final t in _visibleDisplayTags) {
      final s = t.trim();
      if (s.isEmpty || parts.contains(s)) continue;
      parts.add(s);
      if (parts.length >= 5) break;
    }
    return parts.join(' · ');
  }

  void _handleAddArchitectureToCart(BuildContext context) async {
    final pid = (w.productId ?? '').trim();
    final fallback = w.designId.trim();
    final id = pid.isNotEmpty ? pid : fallback;
    if (id.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to add this design to cart.')),
      );
      return;
    }
    CartStore.instance.add(
      CartItem(
        id: id,
        title: w.title.trim().isEmpty ? 'Architecture design' : w.title.trim(),
        subtitle: _architectureCartSubtitle(),
        unitPricePkr: _architectureCartUnitPricePkr(),
        quantity: 1,
        previewImageUrl: (w.previewImageUrl ?? '').trim().isEmpty
            ? null
            : w.previewImageUrl!.trim(),
        categoryId: 'architecture',
      ),
    );
    if (!context.mounted) return;
    await _showAddToCartBubbleOnce(context);
    if (!context.mounted) return;
    _showAddedToCartSnackBar(context);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!context.mounted) return;
    await AppRouter.push(context, AppRouter.homeOwnerCheckout);
  }

  void _showAddedToCartSnackBar(BuildContext context) {
    final label = w.title.trim().isEmpty ? 'Item' : w.title.trim();
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label added to cart',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        backgroundColor: AppColors.primaryGrStart,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _showAddToCartBubbleOnce(BuildContext context) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final animationFuture = showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.12),
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, _, _) => const SizedBox.shrink(),
      transitionBuilder: (dialogContext, animation, _, _) {
        final scale = CurvedAnimation(
          parent: animation,
          curve: Curves.elasticOut,
        );
        return Center(
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.35, end: 1).animate(scale),
            child: FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.primaryGrGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryGrStart.withValues(alpha: 0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.shopping_cart_outlined,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          ),
        );
      },
    );
    await Future<void>.delayed(const Duration(milliseconds: 480));
    if (navigator.mounted) {
      navigator.pop();
    }
    await animationFuture;
  }

  /// Launches the correct estimate / dimensions flow after "Select Design".
  void _handleSelectDesignTap(BuildContext context) {
    if (w.isCeilingsFlow) {
      AppRouter.push(
        context,
        AppRouter.homeOwnerCeilingsDimensions,
        arguments: {
          'designId': w.designId,
          'title': w.title,
          'description': w.description,
          'previewImageAsset': w.previewImageUrl ?? w.previewImageAsset,
          if (w.previewImageAssets != null && w.previewImageAssets!.isNotEmpty)
            'previewImageAssets': w.previewImageAssets,
          'flowKind': 'ceilings',
          'flowLabel': w.flowLabel,
          if (w.ceilingRoomId != null && w.ceilingRoomId!.trim().isNotEmpty)
            'ceilingRoomId': w.ceilingRoomId!.trim(),
          if (w.productId != null && w.productId!.trim().isNotEmpty)
            'productId': w.productId!.trim(),
          if (_materialPricePerSqft != null)
            'materialPricePerSqft': _materialPricePerSqft,
          if (w.boardEstimateMode) 'boardEstimateMode': true,
          if (w.boardEstimateId != null) 'boardEstimateId': w.boardEstimateId,
        },
      );
      return;
    }
    if (w.isSafetyGrillsFlow ||
        w.isMainGateFlow ||
        w.isEntranceDoorFlow ||
        w.isRoomDoorFlow) {
      final nextFlowKind = w.isMainGateFlow
          ? 'mainGate'
          : w.isEntranceDoorFlow
          ? 'entranceDoor'
          : w.isRoomDoorFlow
          ? 'roomDoor'
          : 'safetyGrills';
      AppRouter.push(
        context,
        AppRouter.homeOwnerSafetyGrillsDimensions,
        arguments: {
          'designId': w.designId,
          'title': w.title,
          'description': w.description,
          'previewImageAsset': w.previewImageUrl ?? w.previewImageAsset,
          if (w.previewImageAssets != null && w.previewImageAssets!.isNotEmpty)
            'previewImageAssets': w.previewImageAssets,
          'flowKind': nextFlowKind,
          'flowLabel': w.flowLabel,
          if (w.railingsGrillsLine != null &&
              w.railingsGrillsLine!.trim().isNotEmpty)
            'railingsGrillsLine': w.railingsGrillsLine!.trim(),
          if (w.productId != null && w.productId!.trim().isNotEmpty)
            'productId': w.productId!.trim(),
          if (_materialPricePerSqft != null)
            'materialPricePerSqft': _materialPricePerSqft,
          if (w.isMainGateFlow && _pillarUiLabelFromProduct != null)
            'prefillPillarOption': _pillarUiLabelFromProduct,
          if (w.boardEstimateMode) 'boardEstimateMode': true,
          if (w.boardEstimateId != null) 'boardEstimateId': w.boardEstimateId,
        },
      );
      return;
    }
    if (w.flowKind == 'aluminumPanel') {
      if (w.galleryFirstToMeasurements) {
        final productRate = _materialPricePerSqft;
        if (productRate == null || productRate <= 0) {
          unawaited(
            AppMessagePopup.show(
              context,
              message:
                  'This wardrobe panel does not have an estimate price yet.',
            ),
          );
          return;
        }
        AppRouter.push(
          context,
          AppRouter.homeOwnerAluminumPanels,
          arguments: <String, dynamic>{
            'galleryFirstToSummary': true,
            'designId': w.designId,
            if (w.productId?.trim().isNotEmpty == true)
              'productId': w.productId!.trim(),
            'title': w.title,
            'previewImageAsset': w.previewImageAsset,
            'previewImageUrl': w.previewImageUrl,
            if (w.galleryImageUrls.isNotEmpty)
              'previewImageAssets': w.galleryImageUrls
            else if (w.previewImageAssets != null &&
                w.previewImageAssets!.isNotEmpty)
              'previewImageAssets': w.previewImageAssets,
            'flowLabel': w.flowLabel ?? 'Wardrobe Panels',
            'materialPricePerSqft': productRate,
            'folderIconId': w.folderIconId,
            if (w.boardEstimateMode) 'boardEstimateMode': true,
            if (w.boardEstimateId != null) 'boardEstimateId': w.boardEstimateId,
          },
        );
        return;
      }
      AppRouter.push(
        context,
        AppRouter.homeOwnerAluminumPanelsSummary,
        arguments: <String, dynamic>{
          'designId': w.designId,
          'title': w.title,
          'previewImageAsset': w.previewImageAsset,
          'previewImageUrl': w.previewImageUrl,
          if (w.previewImageAssets != null && w.previewImageAssets!.isNotEmpty)
            'previewImageAssets': w.previewImageAssets,
          'flowLabel': w.flowLabel ?? 'Wardrobe Panels',
          'length': w.aluminumLengthText ?? '',
          'height': w.aluminumHeightText ?? '',
          'panelCount': w.aluminumPanelCount ?? 1,
          'selectedPanelIndex': w.aluminumSelectedPanelIndex ?? 0,
          'folderIconId': w.folderIconId,
          if (w.boardEstimateMode) 'boardEstimateMode': true,
          if (w.boardEstimateId != null) 'boardEstimateId': w.boardEstimateId,
          'panelDrafts': [
            for (final m in w.aluminumPanelDrafts) Map<String, dynamic>.from(m),
          ],
        },
      );
      return;
    }
    if (w.galleryFirstToMeasurements) {
      final userTitle = (w.homeownerEstimateName ?? '').trim();
      AppRouter.push(
        context,
        AppRouter.homeOwnerWindowEstimateDetails,
        arguments: {
          'windowCount': 1,
          'selectedWindowIndex': 0,
          'windowEstimates': _galleryFirstWindowEstimates(),
          'materialType': 'Aluminum',
          'galleryFirstToSummary': true,
          'designId': w.designId,
          'title': userTitle.isNotEmpty ? userTitle : w.title,
          'previewImageAsset':
              (w.previewImageUrl != null &&
                  w.previewImageUrl!.trim().isNotEmpty)
              ? w.previewImageUrl!.trim()
              : w.previewImageAsset,
          if (w.previewImageAssets != null && w.previewImageAssets!.isNotEmpty)
            'previewImageAssets': w.previewImageAssets,
          'folderIconId': w.folderIconId,
          if (w.boardEstimateMode) 'boardEstimateMode': true,
          if (w.boardEstimateId != null) 'boardEstimateId': w.boardEstimateId,
        },
      );
      return;
    }
    final userTitle = (w.homeownerEstimateName ?? '').trim();
    AppRouter.push(
      context,
      AppRouter.homeOwnerWindowEstimateSummary,
      arguments: {
        'designId': w.designId,
        'title': userTitle.isNotEmpty ? userTitle : w.title,
        'windowEstimates': _windowEstimatesWithInspirationSelection(),
        'previewImageAsset':
            (w.previewImageUrl != null && w.previewImageUrl!.trim().isNotEmpty)
            ? w.previewImageUrl!.trim()
            : w.previewImageAsset,
        if (w.previewImageAssets != null && w.previewImageAssets!.isNotEmpty)
          'previewImageAssets': w.previewImageAssets,
        'materialType': w.materialType,
        'selectedWindowIndex': w.selectedWindowIndexForGallery,
        'folderIconId': w.folderIconId,
        if (w.boardEstimateMode) 'boardEstimateMode': true,
        if (w.boardEstimateId != null) 'boardEstimateId': w.boardEstimateId,
      },
    );
  }

  Widget _buildCompactGradientPill(
    BuildContext context,
    ResponsivePageData data, {
    required String label,
    required VoidCallback onTap,
  }) {
    final radius = data.sr(24);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(14),
            vertical: data.sy(8),
          ),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGrGradient,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(12).clamp(11.0, 13.0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactArPill(BuildContext context, ResponsivePageData data) {
    final radius = data.sr(24);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: () => _openArPlacement(context),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(10),
            vertical: data.sy(8),
          ),
          decoration: BoxDecoration(
            color: AppColors.primaryGrStart.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: AppColors.primaryGrStart.withValues(alpha: 0.28),
            ),
          ),
          child: Icon(
            Icons.view_in_ar_rounded,
            color: AppColors.primaryGrStart,
            size: data.sr(18),
          ),
        ),
      ),
    );
  }

  Widget _estimatesHeadlineText(ResponsivePageData data) {
    return Text(
      w.boardDesignMode ? 'Save Design' : 'Get Estimates',
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkText
            : const Color(0xFF22141E),
        fontSize: data.sp(14).clamp(12.0, 14.0),
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildStickyActionStrip(
    BuildContext context,
    ResponsivePageData data, {
    String? primaryCtaLabel,
    VoidCallback? onPrimaryCta,
  }) {
    final ctaLabel = primaryCtaLabel ?? _stickyPrimaryCtaLabel();
    final ctaTap = onPrimaryCta ?? () => _onStickyPrimaryCta(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _hasArchitectTag
            ? _buildArchitectAvatar(data)
            : _buildBrandLogoInCircle(data),
        SizedBox(width: data.sx(12)),
        Expanded(
          child: Row(
            children: [
              Flexible(
                flex: 0,
                fit: FlexFit.loose,
                child: _hasArchitectTag
                    ? Text(
                        _architectName ?? 'Architect',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkText
                              : const Color(0xFF22141E),
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : _estimatesHeadlineText(data),
              ),
              SizedBox(width: data.sx(6)),
              Icon(
                Icons.verified,
                size: data.sr(20).clamp(18.0, 22.0),
                color: AppColors.primaryGrStart,
              ),
              const Spacer(),
              if (_showArNavigationAction &&
                  !w.boardDesignMode &&
                  !_hasArchitectTag)
                _buildCompactArPill(context, data),
              SizedBox(width: data.sx(8)),
              _buildCompactGradientPill(
                context,
                data,
                label: ctaLabel,
                onTap: ctaTap,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActionNavBar(
    BuildContext context,
    ResponsivePageData data, {
    required double width,
    String? primaryCtaLabel,
    VoidCallback? onPrimaryCta,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navHeight = homeOwnerNavBarContentHeight(data.sy);
    final bottomInset =
        data.homeOwnerShellNavOverlayHeight(context) - navHeight;
    final barRadius = data.sr(28).clamp(22.0, 34.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: Container(
            width: width,
            height: navHeight,
            padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
              borderRadius: BorderRadius.all(Radius.circular(barRadius)),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? const Color(0x33000000)
                      : const Color(0x140F172A),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: _buildStickyActionStrip(
                context,
                data,
                primaryCtaLabel: primaryCtaLabel,
                onPrimaryCta: onPrimaryCta,
              ),
            ),
          ),
        ),
        if (bottomInset > 0.5) SizedBox(width: width, height: bottomInset),
      ],
    );
  }
}

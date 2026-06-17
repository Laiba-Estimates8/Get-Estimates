import 'package:app/app/router/app_router.dart';
import 'package:app/core/feature_flags/home_owner_ar_features.dart';
import 'package:app/core/home_owner/architecture_gallery_slide.dart';
import 'package:app/core/home_owner/architecture_layout_unlock_store.dart';
import 'package:app/core/home_owner/cart_store.dart';
import 'package:app/core/home_owner/design_wishlist.dart';
import 'package:app/core/home_owner/inspiration_user_visible_tags.dart';
import 'package:app/core/home_owner/user_purchased_assets_store.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_back_title_header_row.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/presentation/widgets/summary/home_owner_full_screen_image_gallery.dart';
import 'package:app/presentation/widgets/summary/home_owner_summary_image_tile.dart';
import 'package:app/presentation/widgets/firestore_image.dart';

import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

const double _kInspProductDetailsDesignW = 375.0;
const double _kInspProductDetailsDesignH = 812.0;

/// Matches [_buildHero] carousel height (`data.sy(380).clamp(320, 390)`).
const double _kHeroCarouselLogicalHeight = 430.0;
const Duration _kFirestoreProductFetchTimeout = Duration(seconds: 30);

/// Warm every slide URI (product galleries are typically under 20 images).
const int _kPrecacheAllSlidesLimit = 999;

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
    this.fallbackImageUrl = '',
    this.galleryImageUrls = const <String>[],
    this.description = '',
    this.displayTags = const [],
    this.materialType = 'UPVC',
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

  /// Full-size URL to retry with when [previewImageUrl] is a thumbnail that 404s
  /// (resize extension may not have finished writing the thumbnail yet).
  final String fallbackImageUrl;

  /// All gallery URLs from the [_GalleryItemData], forwarded so the hero
  /// PageView can show every product image immediately — without waiting for
  /// the async `products/{id}` doc fetch in [_loadMaterialPriceFromProduct].
  final List<String> galleryImageUrls;
  final String description;
  final List<String> displayTags;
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
      ..remove('description')
      ..remove('displayTags')
      ..remove('homeownerEstimateName')
      ..remove('folderIconCodePoint')
      ..remove('folderIconId');
    final rawDisplayTags = args['displayTags'];
    final displayTags = inspirationUserVisibleTags(
      rawDisplayTags is List
          ? rawDisplayTags.map((e) => e.toString())
          : const <String>[],
    );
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
    final galleryImageUrls = (args['galleryImageUrls'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    return _InspirationProductDetailsViewModel(
      designId: RouteArgs.string(args, 'designId') ?? 'metallic-silver-gate',
      productId: RouteArgs.string(args, 'productId'),
      title: RouteArgs.string(args, 'title') ?? 'Metallic Silver Gate',
      windowEstimates: RouteArgs.list(args, 'windowEstimates'),
      previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
      previewImageUrl: RouteArgs.string(args, 'previewImageUrl'),
      previewImageAssets: RouteArgs.stringList(args, 'previewImageAssets'),
      fallbackImageUrl: fallbackImageUrl,
      galleryImageUrls: galleryImageUrls,
      description: RouteArgs.string(args, 'description') ?? '',
      displayTags: displayTags,
      materialType: RouteArgs.string(args, 'materialType') ?? 'UPVC',
      isSafetyGrillsFlow:
          RouteArgs.boolValue(args, 'isSafetyGrillsFlow') ?? false,
      isMainGateFlow: RouteArgs.boolValue(args, 'isMainGateFlow') ?? false,
      isEntranceDoorFlow:
          RouteArgs.boolValue(args, 'isEntranceDoorFlow') ?? false,
      isRoomDoorFlow:
          RouteArgs.boolValue(args, 'isRoomDoorFlow') ?? false,
      isCeilingsFlow: RouteArgs.boolValue(args, 'isCeilingsFlow') ?? false,
      flowKind: RouteArgs.string(args, 'flowKind'),
      flowLabel: RouteArgs.string(args, 'flowLabel'),
      railingsGrillsLine: RouteArgs.string(args, 'railingsGrillsLine'),
      ceilingRoomId: RouteArgs.string(args, 'ceilingRoomId'),
      hideActionButtons:
          RouteArgs.boolValue(args, 'hideProductActions') ?? false,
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
  _InspirationProductDetailsViewModel? _vm;

  _InspirationProductDetailsViewModel get w => _vm!;

  double? _materialPricePerSqft;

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
      final snap = await FirebaseFirestore.instance
          .collection('inspiration_gallery')
          .doc(designId)
          .get()
          .timeout(_kFirestoreProductFetchTimeout);
      final pid = (snap.data()?['productId'] ?? '').toString().trim();
      return pid.isEmpty ? null : pid;
    } catch (_) {
      return null;
    }
  }

  /// Filled from `products/{productId}` gallery metadata (architecture uses per-slide lock flags).
  List<ArchitectureGallerySlide> _productGallerySlides = const [];

  List<String> get _visibleDisplayTags =>
      inspirationUserVisibleTags(w.displayTags);

  bool _isReadMoreExpanded = false;
  final PageController _imagePageController = PageController();
  final ScrollController _pageScrollController = ScrollController();
  int _activeImageIndex = 0;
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
    final store = ArchitectureLayoutUnlockStore.instance;
    // Gated layouts still blur without a linked product id (metadata-only browse).
    if (pid.isEmpty) return true;
    if (PurchasedAssetsStore.instance.ownsProduct(pid)) return false;
    if (!store.isReady) return true;
    return !store.isUnlocked(pid);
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
    DesignWishlist.instance.savedDesignsListenable.addListener(
      _onWishlistChanged,
    );
    ArchitectureLayoutUnlockStore.instance.addListener(_onUnlockStoreChanged);
    PurchasedAssetsStore.instance.assetsListenable.addListener(
      _onPurchasedAssetsChanged,
    );
    Future.microtask(_parseRouteArguments);
  }

  void _onUnlockStoreChanged() {
    if (mounted) setState(() {});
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

  double _heroCarouselLogicalHeight(ResponsivePageData data) =>
      data.sy(_kHeroCarouselLogicalHeight).clamp(360.0, 500.0);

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
    for (var i = 0; i < vm.galleryImageUrls.length; i++) {
      final full = vm.galleryImageUrls[i].trim();
      if (full.isEmpty) continue;
      out.add(ArchitectureGallerySlide(uri: full));
    }
    return out;
  }

  Future<void> _precacheGalleryImagesNow(
    Iterable<String> uris, {
    double logicalSize = _kHeroCarouselLogicalHeight,
  }) async {
    if (!mounted) return;
    await FirestoreImagePrecache.warmUris(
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
        FirestoreImagePrecache.warmWindow(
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
      _productGallerySlides = const [];
      _productListedPricePkr = null;
    });
    _precacheAroundActiveImage();
    ArchitectureLayoutUnlockStore.instance.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    _loadMaterialPriceFromProduct();
  }

  Future<void> _loadMaterialPriceFromProduct() async {
    try {
      final pid = await _resolveLinkedProductId();
      if (pid == null || pid.isEmpty) return;

      final snap = await FirebaseFirestore.instance
          .collection('products')
          .doc(pid)
          .get()
          .timeout(_kFirestoreProductFetchTimeout);
      final data = snap.data();
      if (!mounted || data == null) return;

      final price = _materialPriceFromProductDoc(data);
      final pillarUi = _pillarUiLabelFromProductTags(data['tags']);
      final listedPkr = _listedPricePkrFromProductData(data);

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
      });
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

    final primary = resolveFirestoreImageUri(data)?.trim();
    if (out.isEmpty) {
      if (primary != null && primary.isNotEmpty) {
        out.add(primary);
      }
    } else {
      if (primary != null &&
          primary.isNotEmpty &&
          !out.contains(primary) &&
          !isFirestoreResizedThumbnailUri(primary)) {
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
        for (final e in urlsField)
          e.toString().trim(),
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

  static bool _coerceFirestoreBool(dynamic v) =>
      v == true || v == 1 || v == 'true' || v == '1';

  bool _architectureLayoutBlurForRow({
    required String normalizedKind,
    required dynamic lockedOnRow,
    required Map<String, dynamic> wholeDoc,
    required int alignedIndex,
  }) {
    if (normalizedKind != 'layout_plan') return false;
    if (_coerceFirestoreBool(lockedOnRow)) return true;
    final root = wholeDoc['architectureLayoutLocked'];
    if (root is List &&
        alignedIndex >= 0 &&
        alignedIndex < root.length &&
        _coerceFirestoreBool(root[alignedIndex])) {
      return true;
    }
    return false;
  }

  List<ArchitectureGallerySlide>? _slidesFromArchitectureRootMetadata(
    Map<String, dynamic> data,
  ) {
    final kindsRaw = data['architectureImageKinds'];
    if (kindsRaw is! List || kindsRaw.isEmpty) return null;

    final urls = _architectureCanonicalUrlsFromProduct(data);
    if (urls.isEmpty) return null;

    final locksRaw = data['architectureLayoutLocked'];
    bool rootLockAt(int index) =>
        locksRaw is List &&
        index >= 0 &&
        index < locksRaw.length &&
        _coerceFirestoreBool(locksRaw[index]);

    final nKinds = kindsRaw.length;
    final pairCount =
        urls.length < nKinds ? urls.length : nKinds;

    final slides = <ArchitectureGallerySlide>[];
    for (var i = 0; i < pairCount; i++) {
      final kind = kindsRaw[i].toString().toLowerCase().trim();
      slides.add(
        _slideFromFullUri(
          urls[i],
          data,
          index: i,
          blurUntilPurchase: kind == 'layout_plan' && rootLockAt(i),
        ),
      );
    }
    for (var i = pairCount; i < urls.length; i++) {
      slides.add(_slideFromFullUri(urls[i], data, index: i));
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
          final kind =
              (m['architectureImageKind'] ?? '').toString().toLowerCase().trim();
          final blur = _architectureLayoutBlurForRow(
            normalizedKind: kind,
            lockedOnRow: m['lockedUntilPurchase'],
            wholeDoc: data,
            alignedIndex: i,
          );
          out.add(
            _slideFromFullUri(
              fullUri,
              data,
              index: i,
              blurUntilPurchase: blur,
            ),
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
        _slideFromFullUri(flat[i], data, index: i),
    ];
  }

  @override
  void dispose() {
    DesignWishlist.instance.savedDesignsListenable.removeListener(
      _onWishlistChanged,
    );
    ArchitectureLayoutUnlockStore.instance.removeListener(_onUnlockStoreChanged);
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
    m['inspiration_design_id'] = w.designId;
    final pid = w.productId?.trim() ?? '';
    if (pid.isNotEmpty) {
      m['inspiration_product_id'] = pid;
    }
    list[idx] = m;
    return list;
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
    return ResponsivePage(
      designWidth: _kInspProductDetailsDesignW,
      designHeight: _kInspProductDetailsDesignH,
      backgroundColor: isDark ? AppColors.darkBackground : const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        if (_vm == null) {
          return Scaffold(
            backgroundColor: isDark ? AppColors.darkBackground : const Color(0xFFF0F5F3),
            body: Center(
              child: const CircularProgressIndicator(color: Color(0xFF4B8F6F)),
            ),
          );
        }
        final showPayRemainingActionSection =
            w.hideActionButtons && _architectureTerm2RemainingLabel != null;

        final showActionSection = !w.hideActionButtons;
        final showStickyFloater =
            showActionSection || showPayRemainingActionSection;

        /// Clearance stacked above system home indicator — always reserve even when the
        /// product action card is hidden, or the layout thinks the viewport is huge.
        final stackedBottomInset =
            data.homeOwnerShellNavOverlayHeight(context) + data.sy(8);

        final stickyActionFloaterReserve = showStickyFloater
            ? (kShowArInspirationApplyOnWallCta && showActionSection
                  ? data.sy(170).clamp(150.0, 190.0)
                  : data.sy(92).clamp(76.0, 108.0))
            : 0.0;

        final gapBetweenContainers = data.sy(24);

        /// When expanded, omit the tall placeholder spacer under the card so the
        /// description fills toward the overlays instead of hollow gray space.
        final responsiveNavSpacer = _isReadMoreExpanded
            ? data.sy(8)
            : data.height * 0.2;
        final heroHeightForLayout = data.sy(380).clamp(320.0, 390.0);
        final viewportBottomFence =
            stackedBottomInset +
            stickyActionFloaterReserve +
            gapBetweenContainers +
            (_isReadMoreExpanded ? data.sy(4) : 0.0);
        final chromeAboveDesc = _chromeAboveDescription(
          data,
          showTagsBeforeDescription: _visibleDisplayTags.isNotEmpty,
          showArchitecturePrice: _isArchitecturePlotInspirationFlow,
        );
        final chromeBelowDesc =
            data.sy(4) +
            data.sy(22) +
            data.sy(16); // gap, read-more line, card bottom inset
        final descViewportTopOffset =
            heroHeightForLayout + data.sy(16) + chromeAboveDesc;

        /// Raw slack under tags before read-more footer inside the white card.
        final rawExpandedDescViewport =
            data.height -
            descViewportTopOffset -
            viewportBottomFence -
            chromeBelowDesc;

        /// Clamp by layout and by a design cap so prose scrolls inside a compact box,
        /// not "open" into a near full-screen slab that looks like the card inflated.
        const expandedDescHardCapDp = 200.0;
        final expandedHardCapPx = data
            .sy(expandedDescHardCapDp)
            .clamp(136.0, 248.0);
        final expandedDescViewportHeight = math.min(
          math.max(120.0, rawExpandedDescViewport),
          expandedHardCapPx,
        );
        final useTabletShowcaseLayout =
            data.width >= 900 && data.width > (data.height * 1.05);
        final stickyFloaterWidth = useTabletShowcaseLayout
            ? homeOwnerConstrainedContentWidth(
                data,
                tabletWidthFactor: 0.82,
                maxWidth: 920,
              )
            : data.width - data.sx(16);
        return Stack(
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              controller: _pageScrollController,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.only(
                bottom:
                    stackedBottomInset +
                    stickyActionFloaterReserve +
                    gapBetweenContainers +
                    responsiveNavSpacer,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (useTabletShowcaseLayout)
                    _buildTabletShowcaseLayout(
                      context,
                      data,
                      expandedDescriptionViewportHeight:
                          expandedDescViewportHeight,
                    )
                  else ...[
                    _buildHero(context, data),
                    _buildDetailsCard(
                      context,
                      data,
                      expandedDescriptionViewportHeight:
                          expandedDescViewportHeight,
                    ),
                  ],
                  SizedBox(height: responsiveNavSpacer),
                ],
              ),
            ),
            if (showStickyFloater)
              Positioned(
                left: (data.width - stickyFloaterWidth) / 2,
                bottom: stackedBottomInset,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: stickyFloaterWidth,
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(12),
                      vertical: data.sy(10),
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      borderRadius: BorderRadius.circular(data.sr(16)),
                      boxShadow: AppColors.summaryPrimaryCardShadow,
                    ),
                    child: _buildStickyActionStrip(
                      context,
                      data,
                      primaryCtaLabel: showPayRemainingActionSection
                          ? 'Pay Remaining'
                          : null,
                      onPrimaryCta: showPayRemainingActionSection
                          ? () => _handlePayRemaining(context)
                          : null,
                    ),
                  ),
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
  }

  Widget _buildTabletShowcaseLayout(
    BuildContext context,
    ResponsivePageData data, {
    required double expandedDescriptionViewportHeight,
  }) {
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
                onBack: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                    return;
                  }
                  Navigator.of(context).pushReplacementNamed(
                    AppRouter.homeOwnerInspirationGallery,
                    arguments: w.inspirationGalleryBackArguments.isNotEmpty
                        ? w.inspirationGalleryBackArguments
                        : null,
                  );
                },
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
                      expandedDescriptionViewportHeight:
                          expandedDescriptionViewportHeight,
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
                },
                itemBuilder: (context, index) {
                  if (_galleryImages.isEmpty) {
                    return const ColoredBox(color: Color(0xFFE5E7EB));
                  }
                  final slides = _effectiveGallerySlides;
                  final slide =
                      index < slides.length ? slides[index] : null;
                  final memPx =
                      (carouselLogicalH * MediaQuery.devicePixelRatioOf(context))
                          .round();
                  final slideFallback = slide?.fallbackUri?.trim() ?? '';
                  Widget tile = ColoredBox(
                    color: isDark ? AppColors.darkSurface : const Color(0xFFF0F5F3),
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
                        fallbackAsset: 'assets/images/frame_12.png',
                      ),
                    ),
                  );
                  if (slide != null &&
                      _blurLayoutSlide(slide)) {
                    tile = Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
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
                                padding: EdgeInsets.symmetric(horizontal: data.sx(24)),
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
              onBack: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                  return;
                }
                Navigator.of(context).pushReplacementNamed(
                  AppRouter.homeOwnerInspirationGallery,
                  arguments: w.inspirationGalleryBackArguments.isNotEmpty
                      ? w.inspirationGalleryBackArguments
                      : null,
                );
              },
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

  double _chromeAboveDescription(
    ResponsivePageData data, {
    required bool showTagsBeforeDescription,
    bool showArchitecturePrice = false,
  }) {
    double chrome = data.sy(20); // Card top padding before title row.
    chrome += math.max(
      data.sp(20).clamp(16.0, 20.0) * 1.42,
      data.sr(24),
    ); // Title line vs favorite affordance height.
    if (showTagsBeforeDescription) {
      chrome += data.sy(8 + 26 + 6); // Spacing → single-row chip lane → slack.
    }
    if (showArchitecturePrice) {
      chrome += data.sy(8 + 28 + 4); // Spacing → price line → slack.
    }
    chrome += data.sy(12); // Gap before description.
    return chrome;
  }

  Widget _buildDetailsCard(
    BuildContext context,
    ResponsivePageData data, {
    required double expandedDescriptionViewportHeight,
    bool useTabletShowcaseSpacing = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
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
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  w.title,
                  style: TextStyle(
                    color: isDark ? AppColors.darkText : const Color(0xFF22141E),
                    fontSize: useTabletShowcaseSpacing
                        ? data.sp(23).clamp(20.0, 28.0)
                        : data.sp(20).clamp(16.0, 20.0),
                    fontWeight: FontWeight.w700,
                    height: useTabletShowcaseSpacing ? 1.08 : null,
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    DesignWishlist.instance.toggle(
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
                  DesignWishlist.instance.isSaved(w.designId)
                      ? Icons.favorite
                      : Icons.favorite_border_rounded,
                  color: DesignWishlist.instance.isSaved(w.designId)
                      ? const Color(0xFFE74C5B)
                      : (isDark ? AppColors.darkMutedText : const Color(0xFFD7D7D7)),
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
          if (_visibleDisplayTags.isNotEmpty) ...[
            SizedBox(height: data.sy(8)),
            Wrap(
              spacing: data.sx(8),
              runSpacing: data.sy(6),
              children:
                  _visibleDisplayTags.map((t) => _TagChip(label: t)).toList(),
            ),
          ],
          if (_isArchitecturePlotInspirationFlow) _buildArchitecturePriceRow(data),
          SizedBox(height: data.sy(12)),
          Builder(
            builder: (_) {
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
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_isReadMoreExpanded)
                    Text(
                      hasDesc ? desc : 'No details',
                      style: textStyle,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    )
                  else
                    SizedBox(
                      height: expandedDescriptionViewportHeight,
                      width: double.infinity,
                      child: ScrollConfiguration(
                        behavior: const _HiddenScrollbarScrollBehavior(),
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Text(
                            hasDesc ? desc : 'No details',
                            style: textStyle,
                          ),
                        ),
                      ),
                    ),
                  if (hasDesc) ...[
                    SizedBox(height: data.sy(4)),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _isReadMoreExpanded = !_isReadMoreExpanded;
                        });
                      },
                      child: Text(
                        _isReadMoreExpanded ? 'Read Less' : 'Read More',
                        style: TextStyle(
                          color: isDark ? AppColors.darkMutedText : const Color(0xFF4A5565),
                          fontSize: data.sp(14).clamp(12.0, 14.0),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTabletGalleryPanel(
    BuildContext context,
    ResponsivePageData data,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stageHeight = (data.height * 0.66).clamp(420.0, 620.0);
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
                      },
                      itemBuilder: (context, index) {
                        if (_galleryImages.isEmpty) {
                          return const ColoredBox(color: Color(0xFFE5E7EB));
                        }
                        final slides = _effectiveGallerySlides;
                        final slide = index < slides.length ? slides[index] : null;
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
                          fit: BoxFit.contain,
                          width: double.infinity,
                          height: double.infinity,
                          memCacheWidth: memPx,
                          memCacheHeight: memPx,
                          fallbackAsset: 'assets/images/frame_12.png',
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
                                          color: Colors.white.withValues(
                                            alpha: 0.95,
                                          ),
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
              separatorBuilder: (_, __) => SizedBox(width: data.sx(8)),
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
                        fallbackAsset: 'assets/images/frame_12.png',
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

  String _stickyPrimaryCtaLabel() =>
      _isArchitecturePlotInspirationFlow ? 'Add to Cart' : 'Select Design';

  void _onStickyPrimaryCta(BuildContext context) {
    if (_isArchitecturePlotInspirationFlow) {
      _handleAddArchitectureToCart(context);
      return;
    }
    _handleSelectDesignTap(context);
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
        const SnackBar(content: Text('Unable to start checkout for this asset.')),
      );
      return;
    }
    final unitPricePkr = _payRemainingUnitPricePkr();
    if (unitPricePkr <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Price is still loading. Please try again in a moment.'),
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
    Navigator.of(context).pushNamed(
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
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerCheckout);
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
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
      Navigator.of(context).pushNamed(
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
      Navigator.of(context).pushNamed(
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
        },
      );
      return;
    }
    if (w.flowKind == 'aluminumPanel') {
      Navigator.of(context).pushNamed(
        AppRouter.homeOwnerAluminumPanelsSummary,
        arguments: <String, dynamic>{
          'designId': w.designId,
          'title': w.title,
          'previewImageAsset': w.previewImageAsset,
          'previewImageUrl': w.previewImageUrl,
          if (w.previewImageAssets != null && w.previewImageAssets!.isNotEmpty)
            'previewImageAssets': w.previewImageAssets,
          'flowLabel': w.flowLabel ?? 'Aluminum Panels',
          'length': w.aluminumLengthText ?? '',
          'height': w.aluminumHeightText ?? '',
          'panelCount': w.aluminumPanelCount ?? 1,
          'selectedPanelIndex': w.aluminumSelectedPanelIndex ?? 0,
          'folderIconId': w.folderIconId,
          'panelDrafts': [
            for (final m in w.aluminumPanelDrafts) Map<String, dynamic>.from(m),
          ],
        },
      );
      return;
    }
    final userTitle = (w.homeownerEstimateName ?? '').trim();
    Navigator.of(context).pushNamed(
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

  Widget _estimatesHeadlineText(ResponsivePageData data) {
    return Text(
      'Get Estimates',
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
    final payRemainingMode = primaryCtaLabel != null;

    Widget estimatesWithVerifiedBadge() => Row(
      children: [
        Expanded(child: _estimatesHeadlineText(data)),
        SizedBox(width: data.sx(6)),
        Icon(
          Icons.verified,
          size: data.sr(20).clamp(18.0, 22.0),
          color: AppColors.primaryGrStart,
        ),
      ],
    );

    if (kShowArInspirationApplyOnWallCta && !payRemainingMode) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildBrandLogoInCircle(data),
              SizedBox(width: data.sx(12)),
              Expanded(child: estimatesWithVerifiedBadge()),
            ],
          ),
          SizedBox(height: data.sy(10)),
          _buildArDualActionRow(context, data),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildBrandLogoInCircle(data),
        SizedBox(width: data.sx(12)),
        Expanded(
          child: Row(
            children: [
              Flexible(
                flex: 0,
                fit: FlexFit.loose,
                child: _estimatesHeadlineText(data),
              ),
              SizedBox(width: data.sx(6)),
              Icon(
                Icons.verified,
                size: data.sr(20).clamp(18.0, 22.0),
                color: AppColors.primaryGrStart,
              ),
              const Spacer(),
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

  void _showComingSoon(BuildContext context, ResponsivePageData data) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(
          data.sx(24),
          data.sy(28),
          data.sx(24),
          data.sy(36),
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(data.sr(24)),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: data.sx(40),
              height: data.sy(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(data.sr(4)),
              ),
            ),
            SizedBox(height: data.sy(24)),
            Container(
              width: data.sr(64),
              height: data.sr(64),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.view_in_ar_rounded,
                color: Colors.white,
                size: data.sr(32),
              ),
            ),
            SizedBox(height: data.sy(16)),
            Text(
              'Coming Soon',
              style: TextStyle(
                color: const Color(0xFF22141E),
                fontSize: data.sp(20).clamp(18.0, 22.0),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: data.sy(8)),
            Text(
              'The AR wall visualizer is on its way.\nStay tuned for an exciting update!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF6B7280),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                height: 1.5,
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: data.sy(28)),
            SizedBox(
              width: double.infinity,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  child: Container(
                    height: data.sy(46).clamp(42.0, 46.0),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGrGradient,
                      borderRadius: BorderRadius.circular(data.sr(12)),
                    ),
                    child: Center(
                      child: Text(
                        'Got it',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(15).clamp(13.0, 15.0),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Full-width paired CTAs used only when AR "Apply On Wall" is enabled.
  Widget _buildArDualActionRow(BuildContext context, ResponsivePageData data) {
    final radius = data.sr(12);
    final buttonHeight = data.sy(46).clamp(42.0, 46.0);
    return Row(
      children: [
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _onStickyPrimaryCta(context),
              borderRadius: BorderRadius.circular(radius),
              child: Container(
                height: buttonHeight,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(radius),
                ),
                child: Center(
                  child: Text(
                    _stickyPrimaryCtaLabel(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: data.sx(16)),
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _showComingSoon(context, data),
              borderRadius: BorderRadius.circular(radius),
              child: Container(
                height: buttonHeight,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(radius),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Apply On Wall',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: data.sx(4)),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: data.sx(4),
                        vertical: data.sy(1),
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Color.fromRGBO(255, 255, 255, 0.7),
                        ),
                        borderRadius: BorderRadius.circular(data.sr(8)),
                      ),
                      child: Text(
                        'AR',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(9).clamp(8.0, 9.0),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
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

/// Scrollbars are hidden for nested description scroll views (read-more body).
class _HiddenScrollbarScrollBehavior extends MaterialScrollBehavior {
  const _HiddenScrollbarScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF0F5F3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isDark ? AppColors.darkMutedText : const Color(0xFF646464),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

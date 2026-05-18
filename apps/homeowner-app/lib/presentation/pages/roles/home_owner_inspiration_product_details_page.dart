import 'package:app/app/router/app_router.dart';
import 'package:app/core/feature_flags/home_owner_ar_features.dart';
import 'package:app/core/home_owner/design_wishlist.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/presentation/widgets/summary/home_owner_full_screen_image_gallery.dart';
import 'package:app/presentation/widgets/summary/home_owner_summary_image_tile.dart';
import 'package:app/presentation/widgets/firestore_image.dart';

import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const double _kInspProductDetailsDesignW = 375.0;
const double _kInspProductDetailsDesignH = 812.0;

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
    this.description = '',
    this.displayTags = const [],
    this.materialType = 'UPVC',
    this.isSafetyGrillsFlow = false,
    this.isMainGateFlow = false,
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
  final String description;
  final List<String> displayTags;
  final String materialType;
  final bool isSafetyGrillsFlow;
  final bool isMainGateFlow;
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
    final displayTags = rawDisplayTags is List
        ? rawDisplayTags.map((e) => e.toString()).toList()
        : <String>[];
    final rawAlDrafts = args['panelDrafts'];
    final aluminumPanelDrafts = <Map<String, dynamic>>[];
    if (rawAlDrafts is List) {
      for (final e in rawAlDrafts) {
        if (e is Map) {
          aluminumPanelDrafts.add(Map<String, dynamic>.from(e));
        }
      }
    }
    return _InspirationProductDetailsViewModel(
      designId: RouteArgs.string(args, 'designId') ?? 'metallic-silver-gate',
      productId: RouteArgs.string(args, 'productId'),
      title: RouteArgs.string(args, 'title') ?? 'Metallic Silver Gate',
      windowEstimates: RouteArgs.list(args, 'windowEstimates'),
      previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
      previewImageUrl: RouteArgs.string(args, 'previewImageUrl'),
      previewImageAssets: RouteArgs.stringList(args, 'previewImageAssets'),
      description: RouteArgs.string(args, 'description') ?? '',
      displayTags: displayTags,
      materialType: RouteArgs.string(args, 'materialType') ?? 'UPVC',
      isSafetyGrillsFlow:
          RouteArgs.boolValue(args, 'isSafetyGrillsFlow') ?? false,
      isMainGateFlow: RouteArgs.boolValue(args, 'isMainGateFlow') ?? false,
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

  /// Filled from `products/{productId}` when the gallery doc only mirrors a
  /// primary image but the product stores multiple `imageUrls` / `imageCodes`.
  List<String> _productGalleryUrls = const [];

  bool _isReadMoreExpanded = false;
  final PageController _imagePageController = PageController();
  final ScrollController _pageScrollController = ScrollController();
  int _activeImageIndex = 0;
  List<String> get _galleryImages {
    final list = w.previewImageAssets;
    if (list != null && list.isNotEmpty) {
      return list;
    }
    if (_productGalleryUrls.isNotEmpty) {
      return _productGalleryUrls;
    }
    final url = w.previewImageUrl;
    if (url != null && url.trim().isNotEmpty) {
      return [url.trim()];
    }
    final asset = w.previewImageAsset;
    if (asset != null && asset.trim().isNotEmpty) {
      return [asset.trim()];
    }
    return [];
  }

  void _onWishlistChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    DesignWishlist.instance.savedDesignsListenable.addListener(
      _onWishlistChanged,
    );
    Future.microtask(_parseRouteArguments);
  }

  void _parseRouteArguments() {
    if (!mounted) return;
    setState(() {
      _vm = _InspirationProductDetailsViewModel.parse(widget.routeArguments);
    });
    _loadMaterialPriceFromProduct();
  }

  Future<void> _loadMaterialPriceFromProduct() async {
    final pid = w.productId?.trim() ?? '';
    if (pid.isEmpty) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('products')
          .doc(pid)
          .get();
      final data = snap.data();
      if (!mounted || data == null) return;

      final price = _materialPriceFromProductDoc(data);
      final pillarUi = _pillarUiLabelFromProductTags(data['tags']);

      final fromProduct = _galleryUrlsFromProductDocument(data);

      setState(() {
        if (pillarUi != null) {
          _pillarUiLabelFromProduct = pillarUi;
        }
        if (price != null) {
          _materialPricePerSqft = price;
        }
        if (fromProduct.isNotEmpty &&
            (w.previewImageAssets == null || w.previewImageAssets!.isEmpty)) {
          _productGalleryUrls = fromProduct;
        }
      });
    } catch (_) {
      /* ignore */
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

    if (out.isEmpty) {
      final primary = resolveFirestoreImageUri(data)?.trim();
      if (primary != null && primary.isNotEmpty) {
        out.add(primary);
      }
    } else {
      final primary = resolveFirestoreImageUri(data)?.trim();
      if (primary != null && primary.isNotEmpty && !out.contains(primary)) {
        out.insert(0, primary);
      }
    }

    return out;
  }

  @override
  void dispose() {
    DesignWishlist.instance.savedDesignsListenable.removeListener(
      _onWishlistChanged,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _kInspProductDetailsDesignW,
      designHeight: _kInspProductDetailsDesignH,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        if (_vm == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF4B8F6F)),
            ),
          );
        }
        final showActionSection = !w.hideActionButtons;

        /// Clearance stacked above system home indicator — always reserve even when the
        /// product action card is hidden, or the layout thinks the viewport is huge.
        final stackedBottomInset =
            data.homeOwnerShellNavOverlayHeight(context) + data.sy(8);

        final stickyActionFloaterReserve = showActionSection
            ? (kShowArInspirationApplyOnWallCta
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
          showTagsBeforeDescription: w.displayTags.isNotEmpty,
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
        return Stack(
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              controller: _pageScrollController,
              physics: const NeverScrollableScrollPhysics(),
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
                  _buildHero(context, data),
                  _buildDetailsCard(
                    context,
                    data,
                    expandedDescriptionViewportHeight:
                        expandedDescViewportHeight,
                  ),
                  SizedBox(height: responsiveNavSpacer),
                ],
              ),
            ),
            if (showActionSection)
              Positioned(
                left: data.sx(8),
                right: data.sx(8),
                bottom: stackedBottomInset,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(12),
                      vertical: data.sy(10),
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(data.sr(16)),
                      boxShadow: AppColors.summaryPrimaryCardShadow,
                    ),
                    child: _buildStickyActionStrip(context, data),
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

  Widget _buildHero(BuildContext context, ResponsivePageData data) {
    return SizedBox(
      width: double.infinity,
      height: data.sy(380).clamp(320.0, 390.0),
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
                },
                itemBuilder: (context, index) {
                  if (_galleryImages.isEmpty) {
                    return const ColoredBox(color: Color(0xFFE5E7EB));
                  }
                  return HomeOwnerSummaryImageTile(
                    uri: _galleryImages[index],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    fallbackAsset: 'assets/images/frame_12.png',
                  );
                },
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
            left: data.sx(16),
            right: data.sx(16),
            child: Row(
              children: [
                InkWell(
                  onTap: () {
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
                SizedBox(width: data.sx(12)),
                Expanded(
                  child: Text(
                    ' ${w.title}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(16).clamp(14.0, 16.0),
                      color: Colors.white,
                    ),
                  ),
                ),
                SizedBox(width: data.sx(39)),
              ],
            ),
          ),
          if (_galleryImages.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: data.sy(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_galleryImages.length, (index) {
                  final active = index == _activeImageIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: EdgeInsets.symmetric(horizontal: data.sx(3)),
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
  }) {
    double chrome = data.sy(20); // Card top padding before title row.
    chrome += math.max(
      data.sp(20).clamp(16.0, 20.0) * 1.42,
      data.sr(24),
    ); // Title line vs favorite affordance height.
    if (showTagsBeforeDescription) {
      chrome += data.sy(8 + 26 + 6); // Spacing → single-row chip lane → slack.
    }
    chrome += data.sy(12); // Gap before description.
    return chrome;
  }

  Widget _buildDetailsCard(
    BuildContext context,
    ResponsivePageData data, {
    required double expandedDescriptionViewportHeight,
  }) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: data.sy(16)),
      padding: EdgeInsets.fromLTRB(
        data.sx(16),
        data.sy(20),
        data.sx(16),
        data.sy(16),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(18)),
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
                    color: const Color(0xFF22141E),
                    fontSize: data.sp(20).clamp(16.0, 20.0),
                    fontWeight: FontWeight.w700,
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
                      : const Color(0xFFD7D7D7),
                  size: data.sr(24),
                ),
              ),
            ],
          ),
          if (w.displayTags.isNotEmpty) ...[
            SizedBox(height: data.sy(8)),
            Wrap(
              spacing: data.sx(8),
              runSpacing: data.sy(6),
              children: w.displayTags.map((t) => _TagChip(label: t)).toList(),
            ),
          ],
          SizedBox(height: data.sy(12)),
          Builder(
            builder: (_) {
              final desc = w.description.trim();
              final hasDesc = desc.isNotEmpty;
              final textStyle = TextStyle(
                color: hasDesc
                    ? const Color(0xFF22141E)
                    : const Color(0xFF9CA3AF),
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
                          color: const Color(0xFF4A5565),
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

  /// Launches the correct estimate / dimensions flow after "Select Design".
  void _handleSelectDesignTap(BuildContext context) {
    if (w.isCeilingsFlow) {
      Navigator.of(context).pushNamed(
        AppRouter.homeOwnerCeilingsDimensions,
        arguments: {
          'designId': w.designId,
          'title': w.title,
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
    if (w.isSafetyGrillsFlow || w.isMainGateFlow) {
      Navigator.of(context).pushNamed(
        AppRouter.homeOwnerSafetyGrillsDimensions,
        arguments: {
          'designId': w.designId,
          'title': w.title,
          'previewImageAsset': w.previewImageUrl ?? w.previewImageAsset,
          if (w.previewImageAssets != null && w.previewImageAssets!.isNotEmpty)
            'previewImageAssets': w.previewImageAssets,
          'flowKind': w.isMainGateFlow ? 'mainGate' : 'safetyGrills',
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

  Widget _buildCompactSelectDesignButton(
    BuildContext context,
    ResponsivePageData data,
  ) {
    final radius = data.sr(10);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: () => _handleSelectDesignTap(context),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(10),
            vertical: data.sy(6),
          ),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGrGradient,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Text(
            'Select Design',
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(13).clamp(11.0, 13.0),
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
        color: const Color(0xFF22141E),
        fontSize: data.sp(14).clamp(12.0, 14.0),
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildStickyActionStrip(
    BuildContext context,
    ResponsivePageData data,
  ) {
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

    if (kShowArInspirationApplyOnWallCta) {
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
              _buildCompactSelectDesignButton(context, data),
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
              onTap: () => _handleSelectDesignTap(context),
              borderRadius: BorderRadius.circular(radius),
              child: Container(
                height: buttonHeight,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(radius),
                ),
                child: Center(
                  child: Text(
                    'Select Design',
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5F3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF646464),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

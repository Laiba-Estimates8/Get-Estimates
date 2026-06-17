import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/design_wishlist.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_preview_aspect_ratio.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

const double _kInspProductDetailsDesignW = 375.0;
const double _kInspProductDetailsDesignH = 812.0;
const int _kPrecacheAllSlidesLimit = 999;

@immutable
class _FabricatorInspirationProductDetailsViewModel {
  const _FabricatorInspirationProductDetailsViewModel({
    required this.designId,
    required this.title,
    this.productId,
    this.windowEstimates,
    this.previewImageAsset,
    this.previewImageUrl,
    this.fallbackImageUrl = '',
    this.galleryImageUrls = const <String>[],
    this.description = '',
    this.displayTags = const <String>[],
    this.materialType = 'UPVC',
    this.isSafetyGrillsFlow = false,
    this.isMainGateFlow = false,
    this.flowKind,
    this.flowLabel,
    this.hideActionButtons = false,
    this.selectedWindowIndexForGallery = 0,
    this.aluminumPanelCount,
    this.aluminumSelectedPanelIndex,
    this.aluminumLengthText,
    this.aluminumHeightText,
    this.aluminumPanelDrafts = const <Map<String, dynamic>>[],
  });

  final String designId;
  final String title;
  final String? productId;
  final List<dynamic>? windowEstimates;
  final String? previewImageAsset;
  final String? previewImageUrl;
  final String fallbackImageUrl;
  final List<String> galleryImageUrls;
  final String description;
  final List<String> displayTags;
  final String materialType;
  final bool isSafetyGrillsFlow;
  final bool isMainGateFlow;
  final String? flowKind;
  final String? flowLabel;
  final bool hideActionButtons;
  final int selectedWindowIndexForGallery;
  final int? aluminumPanelCount;
  final int? aluminumSelectedPanelIndex;
  final String? aluminumLengthText;
  final String? aluminumHeightText;
  final List<Map<String, dynamic>> aluminumPanelDrafts;

  factory _FabricatorInspirationProductDetailsViewModel.parse(
    Map<String, dynamic> args,
  ) {
    final rawAlDrafts = args['panelDrafts'];
    final aluminumPanelDrafts = <Map<String, dynamic>>[];
    if (rawAlDrafts is List) {
      for (final entry in rawAlDrafts) {
        if (entry is Map) {
          aluminumPanelDrafts.add(Map<String, dynamic>.from(entry));
        }
      }
    }

    return _FabricatorInspirationProductDetailsViewModel(
      designId: RouteArgs.string(args, 'designId') ?? 'metallic-silver-gate',
      title: RouteArgs.string(args, 'title') ?? 'Metallic Silver Gate',
      productId: RouteArgs.string(args, 'productId'),
      windowEstimates: RouteArgs.list(args, 'windowEstimates'),
      previewImageAsset: RouteArgs.string(args, 'previewImageAsset'),
      previewImageUrl: RouteArgs.string(args, 'previewImageUrl'),
      fallbackImageUrl: RouteArgs.string(args, 'fallbackImageUrl') ?? '',
      galleryImageUrls: (RouteArgs.list(args, 'galleryImageUrls') ?? const [])
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false),
      description: RouteArgs.string(args, 'description') ?? '',
      displayTags: (RouteArgs.list(args, 'displayTags') ?? const [])
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false),
      materialType: RouteArgs.string(args, 'materialType') ?? 'UPVC',
      isSafetyGrillsFlow:
          RouteArgs.boolValue(args, 'isSafetyGrillsFlow') ?? false,
      isMainGateFlow: RouteArgs.boolValue(args, 'isMainGateFlow') ?? false,
      flowKind: RouteArgs.string(args, 'flowKind'),
      flowLabel: RouteArgs.string(args, 'flowLabel'),
      hideActionButtons:
          RouteArgs.boolValue(args, 'hideProductActions') ?? false,
      selectedWindowIndexForGallery:
          RouteArgs.intValue(args, 'selectedWindowIndex') ?? 0,
      aluminumPanelCount: RouteArgs.intValue(args, 'panelCount'),
      aluminumSelectedPanelIndex:
          RouteArgs.intValue(args, 'selectedPanelIndex'),
      aluminumLengthText: RouteArgs.string(args, 'length'),
      aluminumHeightText: RouteArgs.string(args, 'height'),
      aluminumPanelDrafts: aluminumPanelDrafts,
    );
  }
}

class FabricatorInspirationProductDetailsPage extends StatefulWidget {
  const FabricatorInspirationProductDetailsPage({
    super.key,
    required this.routeArguments,
  });

  final Map<String, dynamic> routeArguments;

  @override
  State<FabricatorInspirationProductDetailsPage> createState() =>
      _FabricatorInspirationProductDetailsPageState();
}

class _FabricatorInspirationProductDetailsPageState
    extends State<FabricatorInspirationProductDetailsPage> {
  _FabricatorInspirationProductDetailsViewModel? _vm;

  _FabricatorInspirationProductDetailsViewModel get w => _vm!;

  bool _isReadMoreExpanded = false;
  final PageController _imagePageController = PageController();
  final ScrollController _pageScrollController = ScrollController();
  int _activeImageIndex = 0;
  double _heroPreviewAspectRatio = kLandscapePreviewAspectRatio;

  List<String> get _galleryImages {
    if (w.galleryImageUrls.isNotEmpty) {
      return w.galleryImageUrls;
    }
    final fallbackUrl = w.fallbackImageUrl.trim();
    if (fallbackUrl.isNotEmpty) {
      return [fallbackUrl];
    }
    final url = w.previewImageUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      return [url];
    }
    final asset = w.previewImageAsset?.trim() ?? '';
    if (asset.isNotEmpty) {
      return [asset];
    }
    return const [];
  }

  List<String> get _visibleDisplayTags {
    final seen = <String>{};
    final out = <String>[];
    for (final raw in w.displayTags) {
      final tag = raw.trim();
      final key = tag.toLowerCase();
      if (tag.isEmpty || seen.contains(key)) continue;
      seen.add(key);
      out.add(tag);
    }
    return out;
  }

  double _heroCarouselLogicalHeight(ResponsivePageData data) =>
      (data.width / _heroPreviewAspectRatio).clamp(260.0, 470.0);

  Future<void> _precacheGalleryImagesNow(
    Iterable<String> uris, {
    double logicalSize = 380.0,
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
    double logicalSize = 380.0,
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
      _vm = _FabricatorInspirationProductDetailsViewModel.parse(
        widget.routeArguments,
      );
      _heroPreviewAspectRatio = kLandscapePreviewAspectRatio;
    });
    _syncHeroPreviewAspectRatio();
    _precacheAroundActiveImage();
    if (_galleryImages.isNotEmpty) {
      unawaited(_precacheGalleryImagesNow(_galleryImages.take(3)));
    }
  }

  Future<void> _syncHeroPreviewAspectRatio([int? index]) async {
    if (!mounted || _galleryImages.isEmpty) return;
    final targetIndex = (index ?? _activeImageIndex).clamp(
      0,
      _galleryImages.length - 1,
    );
    final resolved = await resolveFirestorePreviewAspectRatio(
      _galleryImages[targetIndex],
      fallbackUri: targetIndex == 0 ? w.fallbackImageUrl : null,
    );
    if (!mounted) return;
    if ((_heroPreviewAspectRatio - resolved).abs() < 0.001) return;
    setState(() {
      _heroPreviewAspectRatio = resolved;
    });
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_parseRouteArguments);
  }

  @override
  void dispose() {
    _imagePageController.dispose();
    _pageScrollController.dispose();
    super.dispose();
  }

  void _openFullScreenGallery() {
    _FabricatorFullScreenImageGallery.open(
      context,
      images: _galleryImages,
      initialIndex: _activeImageIndex,
      title: w.title,
      fallbackAsset: 'assets/images/frame_12.png',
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
            backgroundColor: Color(0xFFF0F5F3),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF4B8F6F)),
            ),
          );
        }

        final showActionSection = !w.hideActionButtons;
        final bottomNavHeight = data.fabricatorBottomNavOuterHeight;
        final stickyActionFloaterReserve = showActionSection
            ? data.sy(170).clamp(150.0, 190.0)
            : 0.0;
        final gapBetweenContainers = data.sy(24);
        final responsiveNavSpacer =
            _isReadMoreExpanded ? data.sy(8) : data.height * 0.2;
        final stackedBottomInset = bottomNavHeight + data.sy(8);
        final heroHeightForLayout = _heroCarouselLogicalHeight(data);
        final viewportBottomFence =
            stackedBottomInset + stickyActionFloaterReserve + gapBetweenContainers;
        final chromeAboveDesc = _chromeAboveDescription(
          data,
          showTagsBeforeDescription: _visibleDisplayTags.isNotEmpty,
        );
        final chromeBelowDesc = data.sy(4) + data.sy(22) + data.sy(16);
        final descViewportTopOffset =
            heroHeightForLayout + data.sy(16) + chromeAboveDesc;
        final rawExpandedDescViewport =
            data.height -
            descViewportTopOffset -
            viewportBottomFence -
            chromeBelowDesc;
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
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 24,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildStoreSection(data),
                        SizedBox(height: data.sy(12)),
                        _buildActionButtons(context, data),
                      ],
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
  }

  Widget _buildHero(BuildContext context, ResponsivePageData data) {
    final carouselLogicalH = _heroCarouselLogicalHeight(data);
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
                itemCount: _galleryImages.isNotEmpty ? _galleryImages.length : 1,
                onPageChanged: (index) {
                  setState(() {
                    _activeImageIndex = index;
                  });
                  unawaited(_syncHeroPreviewAspectRatio(index));
                  _precacheAroundActiveImage(
                    centerIndex: index,
                    logicalSize: carouselLogicalH,
                  );
                },
                itemBuilder: (context, index) {
                  if (_galleryImages.isEmpty) {
                    return const ColoredBox(color: Color(0xFFE5E7EB));
                  }
                  final memPx =
                      (carouselLogicalH * MediaQuery.devicePixelRatioOf(context))
                          .round();
                  return _FabricatorSummaryImageTile(
                    uri: _galleryImages[index],
                    fallbackUri: index == 0 && w.fallbackImageUrl.isNotEmpty
                        ? w.fallbackImageUrl
                        : null,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    memCacheWidth: memPx,
                    memCacheHeight: memPx,
                    fallbackAsset: 'assets/images/frame_12.png',
                  );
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
            left: data.sx(16),
            right: data.sx(16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                    return;
                  }
                  Navigator.of(context).pushReplacementNamed(
                    AppRouter.fabricatorInspirationGallery,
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
                          : const Color.fromRGBO(255, 255, 255, 0.5),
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
    double chrome = data.sy(20);
    chrome += math.max(
      data.sp(20).clamp(16.0, 20.0) * 1.42,
      data.sr(24),
    );
    if (showTagsBeforeDescription) {
      chrome += data.sy(8 + 26 + 6);
    }
    chrome += data.sy(12);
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
          if (_visibleDisplayTags.isNotEmpty) ...[
            SizedBox(height: data.sy(8)),
            Wrap(
              spacing: data.sx(8),
              runSpacing: data.sy(6),
              children:
                  _visibleDisplayTags.map((tag) => _TagChip(label: tag)).toList(),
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

  Widget _buildStoreSection(ResponsivePageData data) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
      child: Row(
        children: [
          CircleAvatar(
            radius: data.sr(20),
            backgroundColor: const Color(0xFFE8EEEC),
            child: Icon(
              Icons.storefront_outlined,
              color: AppColors.primaryGrStart,
              size: data.sr(20),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Get Estimates',
                  style: TextStyle(
                    color: const Color(0xFF22141E),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: data.sx(8)),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: data.sx(6),
                    vertical: data.sy(2),
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF059669),
                    borderRadius: BorderRadius.circular(data.sr(16)),
                  ),
                  child: Text(
                    'Verified',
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
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, ResponsivePageData data) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  if (w.isSafetyGrillsFlow || w.isMainGateFlow) {
                    Navigator.of(context).pushNamed(
                      AppRouter.fabricatorSafetyGrillsDimensions,
                      arguments: {
                        'designId': w.designId,
                        'title': w.title,
                        'previewImageAsset':
                            w.previewImageUrl ?? w.previewImageAsset,
                        'flowKind':
                            w.isMainGateFlow ? 'mainGate' : 'safetyGrills',
                        'flowLabel': w.flowLabel,
                      },
                    );
                    return;
                  }
                  if (w.flowKind == 'aluminumPanel') {
                    Navigator.of(context).pushNamed(
                      AppRouter.fabricatorAluminumPanelsSummary,
                      arguments: {
                        'designId': w.designId,
                        'title': w.title,
                        'previewImageAsset': w.previewImageAsset,
                        'flowLabel': w.flowLabel ?? 'Aluminum Panels',
                      },
                    );
                    return;
                  }
                  Navigator.of(context).pushNamed(
                    AppRouter.fabricatorWindowEstimateSummary,
                    arguments: {
                      'designId': w.designId,
                      'title': w.title,
                      'windowEstimates': w.windowEstimates,
                      'previewImageAsset': w.previewImageAsset,
                      'materialType': w.materialType,
                    },
                  );
                },
                borderRadius: BorderRadius.circular(data.sr(12)),
                child: Container(
                  height: data.sy(46).clamp(42.0, 46.0),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGrGradient,
                    borderRadius: BorderRadius.circular(data.sr(12)),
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
                onTap: () => Navigator.of(
                  context,
                ).pushNamed(AppRouter.fabricatorWindowEstimate),
                borderRadius: BorderRadius.circular(data.sr(12)),
                child: Container(
                  height: data.sy(46).clamp(42.0, 46.0),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGrGradient,
                    borderRadius: BorderRadius.circular(data.sr(12)),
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
                            color: const Color.fromRGBO(255, 255, 255, 0.7),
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
      ),
    );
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

double _hardwareViewTopInset(BuildContext context) {
  final view = View.maybeOf(context);
  if (view != null) {
    final logical = view.viewPadding.top / view.devicePixelRatio;
    if (logical > 0) return logical;
  }
  return MediaQuery.viewPaddingOf(context).top;
}

double _hardwareViewBottomInset(BuildContext context) {
  final view = View.maybeOf(context);
  if (view != null) {
    final logical = view.viewPadding.bottom / view.devicePixelRatio;
    if (logical > 0) return logical;
  }
  return MediaQuery.viewPaddingOf(context).bottom;
}

class _FabricatorSummaryImageTile extends StatelessWidget {
  const _FabricatorSummaryImageTile({
    required this.uri,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackAsset = 'assets/images/frame_12.png',
    this.showNetworkProgress = true,
    this.progressPlaceholder,
    this.fallbackUri,
    this.memCacheWidth,
    this.memCacheHeight,
  });

  final String uri;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String fallbackAsset;
  final bool showNetworkProgress;
  final Widget? progressPlaceholder;
  final String? fallbackUri;
  final int? memCacheWidth;
  final int? memCacheHeight;

  @override
  Widget build(BuildContext context) {
    final raw = uri.trim();
    final fallback = Image.asset(
      fallbackAsset,
      fit: fit,
      width: width,
      height: height,
    );
    if (raw.isEmpty) {
      return fallback;
    }
    if (raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('gs://') ||
        raw.startsWith('data:image/')) {
      return FirestoreImage(
        uri: raw,
        fallbackUri: fallbackUri,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: memCacheWidth,
        memCacheHeight: memCacheHeight,
        placeholder: fallback,
        progressPlaceholder: showNetworkProgress
            ? (progressPlaceholder ??
                  const ColoredBox(
                    color: Color(0xFFF0F5F3),
                    child: Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Color(0xFF4C8F70),
                        ),
                      ),
                    ),
                  ))
            : fallback,
        fadeInDuration: Duration.zero,
      );
    }
    return Image.asset(
      raw,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}

class _FabricatorFullScreenImageGallery extends StatefulWidget {
  const _FabricatorFullScreenImageGallery({
    required this.images,
    required this.initialIndex,
    required this.title,
    this.fallbackAsset = 'assets/images/frame_12.png',
  });

  final List<String> images;
  final int initialIndex;
  final String title;
  final String fallbackAsset;

  static void open(
    BuildContext context, {
    required List<String> images,
    int initialIndex = 0,
    String title = 'Preview',
    String fallbackAsset = 'assets/images/frame_12.png',
  }) {
    var list = List<String>.from(images)..removeWhere((s) => s.trim().isEmpty);
    if (list.isEmpty) {
      list = [fallbackAsset];
    }
    final index = initialIndex.clamp(0, list.length - 1);
    Navigator.of(context).push<void>(
      AppRouter.buildDefaultRoute<void>(
        settings: const RouteSettings(
          name: 'fabricator-full-screen-image-gallery',
        ),
        child: _FabricatorFullScreenImageGallery(
          images: list,
          initialIndex: index,
          title: title,
          fallbackAsset: fallbackAsset,
        ),
      ),
    );
  }

  @override
  State<_FabricatorFullScreenImageGallery> createState() =>
      _FabricatorFullScreenImageGalleryState();
}

class _FabricatorFullScreenImageGalleryState
    extends State<_FabricatorFullScreenImageGallery> {
  late final PageController _controller;
  late int _currentIndex;
  bool _pageScrollEnabled = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.images.length - 1);
    _controller = PageController(initialPage: _currentIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefetchAroundCurrentIndex();
    });
  }

  Future<void> _prefetchAroundCurrentIndex() async {
    await FirestoreImagePrecache.warmWindow(
      context,
      widget.images,
      centerIndex: _currentIndex,
      ahead: 2,
      behind: 1,
      logicalTileSize: 520,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onActivePageZoomChanged(bool zoomed) {
    if (_pageScrollEnabled == !zoomed) return;
    setState(() => _pageScrollEnabled = !zoomed);
  }

  @override
  Widget build(BuildContext context) {
    final topObstacle = _hardwareViewTopInset(context);
    final bottomObstacle = _hardwareViewBottomInset(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            physics: _pageScrollEnabled
                ? const PageScrollPhysics()
                : const NeverScrollableScrollPhysics(),
            itemCount: widget.images.isNotEmpty ? widget.images.length : 1,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
                _pageScrollEnabled = true;
              });
              unawaited(_prefetchAroundCurrentIndex());
            },
            itemBuilder: (context, index) {
              if (widget.images.isEmpty) {
                return const Center(
                  child: ColoredBox(color: Color(0xFFE5E7EB)),
                );
              }
              final uri = widget.images[index].trim();
              final resolved = uri.isEmpty ? widget.fallbackAsset : uri;
              return _FullScreenZoomImageSlide(
                key: ValueKey<String>('gallery-$index-$resolved'),
                uri: resolved,
                fallbackAsset: widget.fallbackAsset,
                isActive: index == _currentIndex,
                onZoomChanged: _onActivePageZoomChanged,
              );
            },
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Padding(
              padding: EdgeInsets.fromLTRB(8, topObstacle + 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
          if (widget.images.length > 1)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomObstacle + 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(widget.images.length, (index) {
                    final active = index == _currentIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white
                            : const Color.fromRGBO(255, 255, 255, 0.45),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    );
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Widget _fullScreenImageLoadingPlaceholder() => const ColoredBox(
      color: Colors.black,
      child: Center(
        child: SizedBox(
          width: 34,
          height: 34,
          child: CircularProgressIndicator(
            strokeWidth: 2.6,
            color: Colors.white,
          ),
        ),
      ),
    );

class _FullScreenZoomImageSlide extends StatefulWidget {
  const _FullScreenZoomImageSlide({
    super.key,
    required this.uri,
    required this.fallbackAsset,
    required this.isActive,
    required this.onZoomChanged,
  });

  final String uri;
  final String fallbackAsset;
  final bool isActive;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_FullScreenZoomImageSlide> createState() =>
      _FullScreenZoomImageSlideState();
}

class _FullScreenZoomImageSlideState extends State<_FullScreenZoomImageSlide> {
  static const _zoomedScaleThreshold = 1.02;

  final TransformationController _transformController =
      TransformationController();

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_handleTransform);
    WidgetsBinding.instance.addPostFrameCallback((_) => _warmCurrentImage());
  }

  @override
  void dispose() {
    _transformController.removeListener(_handleTransform);
    _transformController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _FullScreenZoomImageSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive && !widget.isActive) {
      _resetZoom(notifyParent: true);
    }
    if (oldWidget.uri != widget.uri) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _warmCurrentImage());
    }
  }

  Future<void> _warmCurrentImage() async {
    if (!mounted || widget.uri.trim().isEmpty) return;
    await FirestoreImagePrecache.warmUris(
      context,
      [widget.uri],
      limit: 1,
      logicalTileSize: 520,
    );
  }

  void _handleTransform() {
    if (!widget.isActive) return;
    final zoomed =
        _transformController.value.getMaxScaleOnAxis() > _zoomedScaleThreshold;
    widget.onZoomChanged(zoomed);
  }

  void _resetZoom({required bool notifyParent}) {
    if (_transformController.value == Matrix4.identity()) {
      if (notifyParent) widget.onZoomChanged(false);
      return;
    }
    _transformController.value = Matrix4.identity();
    if (notifyParent) widget.onZoomChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            transformationController: _transformController,
            minScale: 1,
            maxScale: 5,
            panEnabled: true,
            scaleEnabled: true,
            clipBehavior: Clip.none,
            child: SizedBox.expand(
              child: _FabricatorSummaryImageTile(
                uri: widget.uri,
                fit: BoxFit.contain,
                fallbackAsset: widget.fallbackAsset,
                showNetworkProgress: true,
                progressPlaceholder: _fullScreenImageLoadingPlaceholder(),
                memCacheWidth: 1440,
                memCacheHeight: 1440,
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
        ],
      ),
    );
  }
}

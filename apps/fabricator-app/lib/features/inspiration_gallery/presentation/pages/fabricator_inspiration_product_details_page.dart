import 'package:go_router/go_router.dart';
import 'dart:async' show unawaited;

import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_preview_aspect_ratio.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_product_details.dart';
import 'package:app/features/inspiration_gallery/domain/support/inspiration_description_html.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_product_details_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const double _kInspProductDetailsDesignW = 375.0;
const double _kInspProductDetailsDesignH = 812.0;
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

class FabricatorInspirationProductDetailsPage extends StatefulWidget {
  const FabricatorInspirationProductDetailsPage({super.key});

  @override
  State<FabricatorInspirationProductDetailsPage> createState() =>
      _FabricatorInspirationProductDetailsPageState();
}

class _FabricatorInspirationProductDetailsPageState
    extends State<FabricatorInspirationProductDetailsPage> {
  bool get _showArNavigationAction => false;

  InspirationProductDetails? get _details =>
      context.read<InspirationProductDetailsCubit>().state.details;
  InspirationProductDetails get w => _details!;

  final PageController _imagePageController = PageController();
  final ScrollController _pageScrollController = ScrollController();
  int _activeImageIndex = 0;
  double _heroPreviewAspectRatio = kLandscapePreviewAspectRatio;
  String _initializedDesignId = '';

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
  }

  @override
  void dispose() {
    _imagePageController.dispose();
    _pageScrollController.dispose();
    super.dispose();
  }

  void _openFullScreenGallery() {
    FabricatorFullScreenImageGalleryPage.open(
      context,
      images: _galleryImages,
      initialIndex: _activeImageIndex,
      title: w.title,
      fallbackAsset: 'assets/images/placeholder_image.png',
    );
  }

  void _primeDetailPresentation() {
    final details = _details;
    if (details == null || !mounted) return;
    if (_initializedDesignId == details.designId) return;
    _initializedDesignId = details.designId;
    final maxIndex = _galleryImages.isEmpty ? 0 : _galleryImages.length - 1;
    final initialIndex = details.selectedWindowIndexForGallery.clamp(
      0,
      maxIndex,
    );
    _activeImageIndex = initialIndex;
    _heroPreviewAspectRatio = kLandscapePreviewAspectRatio;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_imagePageController.hasClients) {
        _imagePageController.jumpToPage(initialIndex);
      }
      unawaited(_syncHeroPreviewAspectRatio(initialIndex));
      _precacheAroundActiveImage(centerIndex: initialIndex);
      if (_galleryImages.isNotEmpty) {
        unawaited(_precacheGalleryImagesNow(_galleryImages.take(3)));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<
      InspirationProductDetailsCubit,
      InspirationProductDetailsState
    >(
      listenWhen: (previous, current) =>
          previous.details?.designId != current.details?.designId &&
          current.details != null,
      listener: (context, state) => _primeDetailPresentation(),
      child: ResponsivePage(
        designWidth: _kInspProductDetailsDesignW,
        designHeight: _kInspProductDetailsDesignH,
        backgroundColor: AppColors.pageBackground(context),
        statusBarForegroundColor: Colors.white,
        builder: (context, data) {
          final detailsState = context
              .watch<InspirationProductDetailsCubit>()
              .state;
          if (detailsState.details == null) {
            return Scaffold(
              backgroundColor: AppColors.pageBackground(context),
              body: const Center(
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
          final responsiveNavSpacer = data.sy(18);
          final stackedBottomInset = bottomNavHeight + data.sy(8);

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
                    _buildHero(context, data),
                    _buildDetailsCard(context, data),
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
                        color: AppColors.surfaceFor(context),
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
      ),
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
                itemCount: _galleryImages.isNotEmpty
                    ? _galleryImages.length
                    : 1,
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
                      (carouselLogicalH *
                              MediaQuery.devicePixelRatioOf(context))
                          .round();
                  return _FabricatorSummaryImageTile(
                    uri: _galleryImages[index],
                    fallbackUri: index == 0 && w.fallbackImageUrl.isNotEmpty
                        ? w.fallbackImageUrl
                        : null,
                    fit: BoxFit.fill,
                    width: double.infinity,
                    height: double.infinity,
                    memCacheWidth: memPx,
                    memCacheHeight: memPx,
                    fallbackAsset: 'assets/images/placeholder_image.png',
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
            child: FabricatorBackTitleHeaderRow(
              data: data,
              title: '',
              foregroundColor: Colors.white,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                  return;
                }
                context.goNamed(AppRouter.fabricatorInspirationGallery);
              },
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

  Widget _buildDetailsCard(BuildContext context, ResponsivePageData data) {
    final detailsState = context.watch<InspirationProductDetailsCubit>().state;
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
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(18)),
        border: isDark ? Border.all(color: AppColors.darkBorder) : null,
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
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF22141E),
                    fontSize: data.sp(20).clamp(16.0, 20.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              InkWell(
                onTap: () => context
                    .read<InspirationProductDetailsCubit>()
                    .toggleWishlist(),
                child: Icon(
                  detailsState.wishlist.isSaved(w.designId)
                      ? Icons.favorite
                      : Icons.favorite_border_rounded,
                  color: detailsState.wishlist.isSaved(w.designId)
                      ? const Color(0xFFE74C5B)
                      : (isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFFD7D7D7)),
                  size: data.sr(24),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(20).clamp(16.0, 22.0)),
          if (detailsState.productLoadFailed)
            TextButton.icon(
              onPressed: () => context.read<InspirationProductDetailsCubit>().retryProduct(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          RichText(
            text: _buildDescriptionTextSpan(
              hasDesc ? desc : detailsState.loadingProduct
                  ? 'Loading product details...' : detailsState.productLoadFailed
                  ? 'Unable to load product details' : 'No details',
              textStyle,
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _buildDescriptionTextSpan(String text, TextStyle textStyle) {
    final html = adaptiveInspirationDescriptionHtml(
      html: w.descriptionHtml,
      text: text,
    ).trim();
    if (html.isEmpty) {
      return TextSpan(
        style: textStyle,
        children: _trimTrailingBreaks(
          _buildPlainDescriptionSpans(text, textStyle),
        ),
      );
    }

    final headingStyle = _descriptionHeadingStyle(textStyle);
    final boldStyle = textStyle.copyWith(fontWeight: FontWeight.w800);
    final italicStyle = textStyle.copyWith(fontStyle: FontStyle.italic);
    final children = <TextSpan>[];
    var isHeading = false;
    var isBold = false;
    var isItalic = false;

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
      return textStyle;
    }

    for (final match in RegExp(r'<[^>]+>|[^<]+').allMatches(html)) {
      final token = match.group(0) ?? '';
      if (token.startsWith('<')) {
        final raw = token
            .replaceAll(RegExp(r'[<>/]'), '')
            .trim()
            .split(RegExp(r'\s+'))
            .first
            .toLowerCase();
        final closing = token.startsWith('</');
        if (RegExp(r'^h[1-6]$').hasMatch(raw)) {
          if (closing) {
            isHeading = false;
            addLineBreak(doubleBreak: true);
          } else {
            addLineBreak(doubleBreak: true);
            isHeading = true;
          }
        } else if (raw == 'p') {
          if (closing) addLineBreak(doubleBreak: true);
        } else if (raw == 'br') {
          addLineBreak();
        } else if (raw == 'strong' || raw == 'b') {
          isBold = !closing;
        } else if (raw == 'em' || raw == 'i') {
          isItalic = !closing;
        } else if (raw == 'li') {
          if (!closing) {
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
        children.add(TextSpan(text: value, style: activeStyle()));
      }
    }
    if (children.isEmpty) {
      return TextSpan(style: textStyle);
    }
    return TextSpan(style: textStyle, children: _trimTrailingBreaks(children));
  }

  List<TextSpan> _buildPlainDescriptionSpans(String text, TextStyle textStyle) {
    final headingStyle = _descriptionHeadingStyle(textStyle);
    final lines = text.split(RegExp(r'\r?\n'));
    final children = <TextSpan>[];
    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        if (children.isNotEmpty) {
          children.add(TextSpan(text: '\n', style: textStyle));
        }
        continue;
      }
      final isHeadingLike =
          line.length <= 48 &&
          !line.endsWith('.') &&
          !line.endsWith(',') &&
          line.split(RegExp(r'\s+')).length <= 6;
      children.add(
        TextSpan(text: line, style: isHeadingLike ? headingStyle : textStyle),
      );
      children.add(TextSpan(text: '\n', style: textStyle));
    }
    if (children.isEmpty) {
      children.add(TextSpan(text: text, style: textStyle));
    }
    return children;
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
                  final action = context
                      .read<InspirationProductDetailsCubit>()
                      .buildSelectionAction();
                  if (action == null) return;
                  context.pushNamed(action.routeName, extra: action.arguments);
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
          if (_showArNavigationAction) ...[
            SizedBox(width: data.sx(16)),
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () =>
                      context.pushNamed(AppRouter.fabricatorWindowEstimate),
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
        ],
      ),
    );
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
    this.fallbackAsset = 'assets/images/placeholder_image.png',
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

class FabricatorFullScreenImageGalleryPage extends StatefulWidget {
  const FabricatorFullScreenImageGalleryPage({
    super.key,
    required this.images,
    required this.initialIndex,
    required this.title,
    this.fallbackAsset = 'assets/images/placeholder_image.png',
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
    String fallbackAsset = 'assets/images/placeholder_image.png',
  }) {
    var list = List<String>.from(images)..removeWhere((s) => s.trim().isEmpty);
    if (list.isEmpty) {
      list = [fallbackAsset];
    }
    final index = initialIndex.clamp(0, list.length - 1);
    context.pushNamed(
      AppRouter.fabricatorFullScreenImageGallery,
      extra: FullScreenImageGalleryRoutePayload(
        images: list,
        initialIndex: index,
        title: title,
        fallbackAsset: fallbackAsset,
      ),
    );
  }

  @override
  State<FabricatorFullScreenImageGalleryPage> createState() =>
      _FabricatorFullScreenImageGalleryState();
}

class _FabricatorFullScreenImageGalleryState
    extends State<FabricatorFullScreenImageGalleryPage> {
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
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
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
      child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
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
  static const _doubleTapZoomScale = 3.0;

  final TransformationController _transformController =
      TransformationController();
  TapDownDetails? _doubleTapDetails;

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
          LayoutBuilder(
            builder: (context, constraints) {
              void handleDoubleTap() {
                final currentScale = _transformController.value
                    .getMaxScaleOnAxis();
                if (currentScale > _zoomedScaleThreshold) {
                  _resetZoom(notifyParent: true);
                  return;
                }

                final tapPosition =
                    _doubleTapDetails?.localPosition ??
                    Offset(constraints.maxWidth / 2, constraints.maxHeight / 2);
                final translateX =
                    constraints.maxWidth / 2 -
                    (tapPosition.dx * _doubleTapZoomScale);
                final translateY =
                    constraints.maxHeight / 2 -
                    (tapPosition.dy * _doubleTapZoomScale);
                final zoomedMatrix = Matrix4.identity()
                  ..setEntry(0, 0, _doubleTapZoomScale)
                  ..setEntry(1, 1, _doubleTapZoomScale)
                  ..setEntry(0, 3, translateX)
                  ..setEntry(1, 3, translateY);
                _transformController.value = zoomedMatrix;
                widget.onZoomChanged(true);
              }

              return GestureDetector(
                onDoubleTapDown: (details) => _doubleTapDetails = details,
                onDoubleTap: handleDoubleTap,
                child: InteractiveViewer(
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
              );
            },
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

import 'dart:ui' show ImageFilter;

import 'package:app/app/router/app_router.dart';
import 'package:app/presentation/widgets/summary/home_owner_summary_image_tile.dart';
import 'package:flutter/material.dart';

/// Reads the **hardware** safe-area inset for the Flutter view backing [context].
///
/// Global [MaterialApp.builder] on iOS calls [MediaQuery.removePadding](removeTop: true).
/// In current Flutter ([MediaQueryData.removePadding]), that also adjusts
/// `viewPadding.top` to roughly `top - padding.top`, which becomes **0** when those
/// were equal — so neither [SafeArea] nor [MediaQuery.viewPaddingOf] can tell us where
/// the Dynamic Island/status bar sits. Those values live on [FlutterView] instead
/// (`ViewPadding` is in physical pixels; divide by [FlutterView.devicePixelRatio]).
double _hardwareViewTopInset(BuildContext context) {
  final v = View.maybeOf(context);
  if (v != null) {
    final logical = v.viewPadding.top / v.devicePixelRatio;
    if (logical > 0) {
      return logical;
    }
  }
  return MediaQuery.viewPaddingOf(context).top;
}

double _hardwareViewBottomInset(BuildContext context) {
  final v = View.maybeOf(context);
  if (v != null) {
    final logical = v.viewPadding.bottom / v.devicePixelRatio;
    if (logical > 0) {
      return logical;
    }
  }
  return MediaQuery.viewPaddingOf(context).bottom;
}
/// Black full-screen [PageView] with pinch-to-zoom; swipe when [images] has
/// more than one entry. Same asset/URL rules as [HomeOwnerSummaryImageTile].
class HomeOwnerFullScreenImageGallery extends StatefulWidget {
  const HomeOwnerFullScreenImageGallery({
    super.key,
    required this.images,
    this.initialIndex = 0,
    this.title = 'Preview',
    this.fallbackAsset = 'assets/images/frame_12.png',
    this.blurredSlideMask,
  });

  final List<String> images;
  final int initialIndex;
  final String title;
  final String fallbackAsset;

  /// When non-null and the entry is true, that slide stays blurred until purchase flows unlock it.
  final List<bool>? blurredSlideMask;

  static void open(
    BuildContext context, {
    required List<String> images,
    int initialIndex = 0,
    String title = 'Preview',
    String fallbackAsset = 'assets/images/frame_12.png',
    List<bool>? blurredSlideMask,
  }) {
    var list = List<String>.from(images)..removeWhere((s) => s.trim().isEmpty);
    List<bool>? mask = blurredSlideMask;
    if (list.isEmpty) {
      list = [fallbackAsset];
      mask = null;
    }
    final i = initialIndex.clamp(0, list.length - 1);
    Navigator.of(context).push<void>(
      AppRouter.buildDefaultRoute<void>(
        settings: const RouteSettings(name: 'home-owner-full-screen-image-gallery'),
        child: HomeOwnerFullScreenImageGallery(
          images: list,
          initialIndex: i,
          title: title,
          fallbackAsset: fallbackAsset,
          blurredSlideMask: mask,
        ),
      ),
    );
  }

  @override
  State<HomeOwnerFullScreenImageGallery> createState() =>
      _HomeOwnerFullScreenImageGalleryState();
}

class _HomeOwnerFullScreenImageGalleryState
    extends State<HomeOwnerFullScreenImageGallery> {
  late final PageController _controller;
  late int _currentIndex;
  bool _pageScrollEnabled = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.images.length - 1);
    _controller = PageController(initialPage: _currentIndex);

    // Prefetch all original images immediately for instant transitions
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefetchAllImages();
    });
  }

  Future<void> _prefetchAllImages() async {
    for (final uri in widget.images) {
      final trimmed = uri.trim();
      if (trimmed.isNotEmpty) {
        precacheImage(NetworkImage(trimmed), context).catchError((_) {});
      }
    }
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
      // Image stays full-bleed; header/dot offsets use [_hardwareView*Inset],
      // not [MediaQuery.viewPaddingOf], because iOS strips both via
      // [MaterialApp.builder] removeTop (see function doc above).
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
            },
            itemBuilder: (context, index) {
              if (widget.images.isEmpty) {
                return const Center(
                  child: ColoredBox(color: Color(0xFFE5E7EB)),
                );
              }
              final uri = widget.images[index].trim();
              final u = uri.isEmpty ? widget.fallbackAsset : uri;
              final mask = widget.blurredSlideMask;
              final blurred = mask != null &&
                  mask.length == widget.images.length &&
                  index < mask.length &&
                  mask[index];
              return _FullScreenZoomImageSlide(
                key: ValueKey<String>('gallery-$index-$u'),
                uri: u,
                fallbackAsset: widget.fallbackAsset,
                blurred: blurred,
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

/// One gallery slide with pinch-to-zoom; disables [PageView] swipe while zoomed.
class _FullScreenZoomImageSlide extends StatefulWidget {
  const _FullScreenZoomImageSlide({
    super.key,
    required this.uri,
    required this.fallbackAsset,
    required this.blurred,
    required this.isActive,
    required this.onZoomChanged,
  });

  final String uri;
  final String fallbackAsset;
  final bool blurred;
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
  bool _showOptimized = false;

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_handleTransform);

    // Auto-transition from thumbnail to optimized version
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            setState(() => _showOptimized = true);
          }
        });
      }
    });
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

  /// Convert original URL to thumbnail URL (Firebase resize extension path)
  /// Example: gs://bucket/images/photo.jpg → gs://bucket/images/thumbnails/photo_400x400.jpg
  String _getThumbnailUri(String uri) {
    final trimmed = uri.trim();
    if (trimmed.isEmpty) return trimmed;

    // If already a thumbnail URL, return as-is
    if (trimmed.contains('/thumbnails/')) return trimmed;

    // Convert gs:// URL to thumbnail path
    if (trimmed.startsWith('gs://')) {
      final lastSlash = trimmed.lastIndexOf('/');
      if (lastSlash > 0) {
        final directory = trimmed.substring(0, lastSlash);
        final filename = trimmed.substring(lastSlash + 1);
        final nameWithoutExt = filename.lastIndexOf('.') > 0
            ? filename.substring(0, filename.lastIndexOf('.'))
            : filename;
        final ext = filename.lastIndexOf('.') > 0
            ? filename.substring(filename.lastIndexOf('.'))
            : '';
        return '$directory/thumbnails/${nameWithoutExt}_400x400$ext';
      }
    }

    // For HTTPS URLs, convert to thumbnail if possible
    if (trimmed.startsWith('http')) {
      // Replace with thumbnail path if supported
      if (trimmed.contains('/images/')) {
        return trimmed.replaceFirst('/images/', '/images/thumbnails/');
      }
    }

    // Fallback: return original
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    // Progressive loading: thumbnail (400) → optimized (900) → original
    final displayUri = _showOptimized ? widget.uri : _getThumbnailUri(widget.uri);

    Widget viewerChild = Stack(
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
            child: AnimatedOpacity(
              opacity: 1,
              duration: const Duration(milliseconds: 200),
              child: HomeOwnerSummaryImageTile(
                uri: displayUri,
                fit: BoxFit.contain,
                fallbackAsset: widget.fallbackAsset,
                showNetworkProgress: !_showOptimized,
              ),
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
    );

    if (widget.blurred) {
      viewerChild = Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: viewerChild,
            ),
          ),
          Center(
            child: Icon(
              Icons.lock_rounded,
              color: Colors.white.withValues(alpha: 0.92),
              size: 48,
            ),
          ),
        ],
      );
    }

    return SizedBox.expand(child: viewerChild);
  }
}

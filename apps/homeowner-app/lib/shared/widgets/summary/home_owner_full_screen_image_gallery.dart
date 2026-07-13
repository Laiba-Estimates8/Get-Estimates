import 'dart:async' show unawaited;
import 'dart:ui' show ImageFilter;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_image_tile.dart';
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
    this.fallbackAsset = 'assets/images/placeholder_image.png',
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
    String fallbackAsset = 'assets/images/placeholder_image.png',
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
        settings: const RouteSettings(
          name: 'home-owner-full-screen-image-gallery',
        ),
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
              unawaited(_prefetchAroundCurrentIndex());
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
              final blurred =
                  mask != null &&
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
    Widget viewerChild = Stack(
      fit: StackFit.expand,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            void handleDoubleTap() {
              final currentScale =
                  _transformController.value.getMaxScaleOnAxis();
              if (currentScale > _zoomedScaleThreshold) {
                _resetZoom(notifyParent: true);
                return;
              }

              final tapPosition =
                  _doubleTapDetails?.localPosition ??
                  Offset(
                    constraints.maxWidth / 2,
                    constraints.maxHeight / 2,
                  );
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
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTapDown: (details) {
                _doubleTapDetails = details;
              },
              onDoubleTap: handleDoubleTap,
              child: InteractiveViewer(
                transformationController: _transformController,
                minScale: 1,
                maxScale: 5,
                panEnabled: true,
                scaleEnabled: true,
                clipBehavior: Clip.none,
                child: SizedBox.expand(
                  child: HomeOwnerSummaryImageTile(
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

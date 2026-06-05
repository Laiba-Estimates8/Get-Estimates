import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/presentation/widgets/summary/home_owner_full_screen_image_gallery.dart';
import 'package:app/presentation/widgets/summary/home_owner_summary_image_uris.dart';
import 'package:app/presentation/widgets/summary/home_owner_summary_image_tile.dart';
import 'package:flutter/material.dart';

/// Square product preview (rounded) with [PageView] when multiple URIs, dot
/// indicators, and tap to open [HomeOwnerFullScreenImageGallery].
class HomeOwnerSummaryProductImagePreview extends StatefulWidget {
  const HomeOwnerSummaryProductImagePreview({
    super.key,
    required this.data,
    this.imageUris = const [],
    this.fallbackAsset = 'assets/images/frame_12.png',
    this.title = 'Preview',
    this.showOuterFrame = true,
    this.frameBackground = const Color(0xFFF0F5F3),
  });

  final ResponsivePageData data;
  final List<String> imageUris;
  final String fallbackAsset;
  final String title;

  /// When `false`, only the square image area (swipe, dots, tap) is built — for
  /// use inside a parent that already has border/shadow.
  final bool showOuterFrame;
  final Color frameBackground;

  @override
  State<HomeOwnerSummaryProductImagePreview> createState() =>
      _HomeOwnerSummaryProductImagePreviewState();
}

class _HomeOwnerSummaryProductImagePreviewState
    extends State<HomeOwnerSummaryProductImagePreview> {
  late final PageController _pageController;
  int _index = 0;

  List<String> get _displayUris {
    final u = homeOwnerStringListFromDynamic(widget.imageUris);
    if (u.isNotEmpty) return u;
    return [widget.fallbackAsset];
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openFullScreen() {
    HomeOwnerFullScreenImageGallery.open(
      context,
      images: _displayUris,
      initialIndex: _index,
      title: widget.title,
      fallbackAsset: widget.fallbackAsset,
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final r = data.sr(25);
    final uris = _displayUris;
    final n = uris.length;

    final content = ClipRRect(
      borderRadius: BorderRadius.circular(data.sr(24)),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (n <= 1)
              GestureDetector(
                onTap: _openFullScreen,
                behavior: HitTestBehavior.opaque,
                child: HomeOwnerSummaryImageTile(
                  uri: uris.isNotEmpty ? uris.first : widget.fallbackAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  fallbackAsset: widget.fallbackAsset,
                ),
              )
            else
              PageView.builder(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _index = i),
                itemCount: n,
                itemBuilder: (context, i) {
                  return GestureDetector(
                    onTap: _openFullScreen,
                    behavior: HitTestBehavior.opaque,
                    child: HomeOwnerSummaryImageTile(
                      uri: uris[i],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      fallbackAsset: widget.fallbackAsset,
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
                  width: 100,
                  height: 100,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.9,
                      child: Image.asset(
                        'assets/images/home_owner_pdf_watermark.png',
                        fit: BoxFit.contain,
                        colorBlendMode: BlendMode.multiply,
                        color: const Color(0xFF888888),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (n > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: data.sy(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(n, (i) {
                    final active = i == _index;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: EdgeInsets.symmetric(horizontal: data.sx(3)),
                      width: active ? data.sx(14) : data.sx(6),
                      height: data.sy(6),
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFF4C8F70)
                            : const Color(0x66FFFFFF),
                        borderRadius: BorderRadius.circular(data.sr(6)),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
    if (!widget.showOuterFrame) {
      return content;
    }
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.frameBackground,
        borderRadius: BorderRadius.circular(r),
        border: Border.all(color: const Color(0xFF4C8F70)),
        boxShadow: AppColors.summaryPreviewCardShadow,
      ),
      child: content,
    );
  }
}

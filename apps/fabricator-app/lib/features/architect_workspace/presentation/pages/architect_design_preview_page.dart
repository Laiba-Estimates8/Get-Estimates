import '../widgets/architect_description_text.dart';
import 'package:flutter/material.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/firestore_image.dart';

/// Owner preview: the same image-first reading order as Inspiration Gallery.
/// Receives uploaded content; it does not fetch or modify backend records.
class ArchitectDesignPreviewPage extends StatefulWidget {
  const ArchitectDesignPreviewPage({
    super.key,
    required this.title,
    required this.description,
    this.descriptionHtml = '',
    required this.imageUrls,
    required this.status,
    this.backLabel = 'Back to My Designs',
  });

  final String title;
  final String description;
  final String descriptionHtml;
  final List<String> imageUrls;
  final String status;
  final String backLabel;

  @override
  State<ArchitectDesignPreviewPage> createState() =>
      _ArchitectDesignPreviewPageState();
}

class _ArchitectDesignPreviewPageState
    extends State<ArchitectDesignPreviewPage> {
  int _page = 0;

  Widget _image(String uri, BoxFit fit) => FirestoreImage(
    uri: uri,
    fit: fit,
    placeholder: const ColoredBox(
      color: Color(0xFFEAF0ED),
      child: Center(
        child: Icon(Icons.image_outlined, size: 48, color: Colors.grey),
      ),
    ),
  );

  void _zoom(String uri) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Center(child: _image(uri, BoxFit.contain)),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  tooltip: 'Close full image',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.imageUrls;
    final media = MediaQuery.of(context);
    final heroHeight = (media.size.width * 1.08).clamp(280.0, 560.0);
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.zero,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(22),
                ),
                child: SizedBox(
                  height: heroHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (images.isEmpty)
                        const ColoredBox(
                          color: Color(0xFFEAF0ED),
                          child: Center(
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              size: 48,
                            ),
                          ),
                        )
                      else
                        PageView.builder(
                          key: const ValueKey('design-preview-carousel'),
                          itemCount: images.length,
                          onPageChanged: (value) =>
                              setState(() => _page = value),
                          itemBuilder: (_, index) => GestureDetector(
                            onTap: () => _zoom(images[index]),
                            child: _image(images[index], BoxFit.cover),
                          ),
                        ),
                      if (images.length > 1)
                        Positioned(
                          bottom: 18,
                          left: 20,
                          right: 20,
                          child: Center(
                            child: Semantics(
                              label: 'Image ${_page + 1} of ${images.length}',
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black38,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: images.length > 8
                                    ? Text(
                                        '${_page + 1} / ${images.length}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      )
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: List.generate(
                                          images.length,
                                          (index) => AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 3,
                                            ),
                                            width: index == _page ? 18 : 7,
                                            height: 7,
                                            decoration: BoxDecoration(
                                              color: index == _page
                                                  ? Colors.white
                                                  : Colors.white54,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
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
              ),
              const SizedBox(height: 8),
              Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  24,
                  20,
                  32 + media.padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceFor(context),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        color: AppColors.textFor(context),
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.status.toUpperCase(),
                      style: TextStyle(
                        color: AppColors.mutedFor(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 26),
                    Text(
                      'Description',
                      style: TextStyle(
                        color: AppColors.textFor(context),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ArchitectDescriptionText(
                      text: widget.description,
                      formatted: widget.descriptionHtml,
                      style: TextStyle(
                        color: AppColors.textFor(context),
                        fontSize: 16,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            top: media.padding.top + 12,
            left: 16,
            child: IconButton.filled(
              tooltip: widget.backLabel,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF222337),
              ),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

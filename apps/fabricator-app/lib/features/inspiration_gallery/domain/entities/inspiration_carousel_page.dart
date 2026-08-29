import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';

class InspirationCarouselPage {
  const InspirationCarouselPage({
    required this.items,
    required this.totalCount,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<InspirationGalleryItem> items;
  final int totalCount;
  final String nextCursor;
  final bool hasMore;
}

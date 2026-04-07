import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Disk cache for inspiration gallery network images (thumbnails + full res).
/// [stalePeriod] 30 days keeps tiles snappy on repeat visits.
final CacheManager inspirationGalleryImageCacheManager = CacheManager(
  Config(
    'inspirationGalleryImageCache',
    stalePeriod: const Duration(days: 30),
    maxNrOfCacheObjects: 600,
  ),
);

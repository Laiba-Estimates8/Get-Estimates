import 'package:app/core/images/firestore_image_precache.dart';
import 'package:flutter/widgets.dart';

class EstimateImageWarmupService {
  const EstimateImageWarmupService._();

  static Future<void> warmUris(
    BuildContext context,
    Iterable<String> uris, {
    int limit = 12,
    double logicalTileSize = 120,
  }) {
    return FirestoreImagePrecache.warmUris(
      context,
      uris,
      limit: limit,
      logicalTileSize: logicalTileSize,
    );
  }
}

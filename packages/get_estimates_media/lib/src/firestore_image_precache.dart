import 'package:flutter/material.dart';

import 'firestore_data_uri_bytes_cache.dart';
import 'firestore_image_uri_resolver.dart';
import 'firestore_image_uris.dart';
import 'media_cache_key.dart';
import 'media_cache_manager.dart';

class FirestoreImagePrecache {
  FirestoreImagePrecache._();

  static List<String> _window(
    List<String> uris, {
    required int centerIndex,
    required int ahead,
    required int behind,
  }) {
    if (uris.isEmpty) return const <String>[];
    final center = centerIndex.clamp(0, uris.length - 1);
    final indexes = <int>[center];
    for (var step = 1; step <= ahead; step++) {
      final index = center + step;
      if (index < uris.length) indexes.add(index);
    }
    for (var step = 1; step <= behind; step++) {
      final index = center - step;
      if (index >= 0) indexes.add(index);
    }
    return indexes.map((index) => uris[index]).toList(growable: false);
  }

  static Future<void> warmUris(
    BuildContext? context,
    Iterable<String> uris, {
    int limit = 2,
    double logicalTileSize = 180,
  }) async {
    final unique = uris
        .map((uri) => uri.trim())
        .where((uri) => uri.isNotEmpty)
        .toSet()
        .take(limit);
    for (final uri in unique) {
      if (isFirestoreDataImageUri(uri)) {
        await FirestoreDataUriBytesCache.bytesFor(uri);
        continue;
      }
      final networkUrl = await FirestoreImageUriResolver.resolveNetworkUri(uri);
      if (networkUrl == null || networkUrl.isEmpty) continue;
      final key = stableMediaCacheKey(uri);
      final cached = await GetEstimatesMediaCacheManager.instance
          .getFileFromCache(key);
      if (cached != null) continue;
      try {
        await GetEstimatesMediaCacheManager.instance.warmHost(networkUrl);
        await GetEstimatesMediaCacheManager.instance.getSingleFile(
          networkUrl,
          key: key,
          headers: const <String, String>{'Accept': 'image/*'},
        );
      } catch (_) {
        // Prefetch failures are non-blocking; the visible widget owns fallback.
      }
    }
  }

  static Future<void> warmWindow(
    BuildContext? context,
    List<String> uris, {
    required int centerIndex,
    int ahead = 2,
    int behind = 0,
    double logicalTileSize = 180,
  }) => warmUris(
    context,
    _window(uris, centerIndex: centerIndex, ahead: ahead, behind: behind),
    limit: 1 + ahead + behind,
    logicalTileSize: logicalTileSize,
  );
}

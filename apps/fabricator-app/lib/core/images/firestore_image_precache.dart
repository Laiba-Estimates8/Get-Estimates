import 'package:app/core/fabricator/inspiration_gallery_active_query.dart';
import 'package:app/core/fabricator/inspiration_repository.dart';
import 'package:app/core/images/firestore_data_uri_bytes_cache.dart';
import 'package:app/core/images/firestore_image_uri_resolver.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/services/firebase_app_bootstrap.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class FirestoreImagePrecache {
  FirestoreImagePrecache._();

  static List<String> _orderedWindowUris(
    List<String> uris, {
    required int centerIndex,
    int ahead = 2,
    int behind = 1,
  }) {
    if (uris.isEmpty) return const [];
    final ordered = <String>[];
    final seen = <String>{};

    void addAt(int index) {
      if (index < 0 || index >= uris.length) return;
      final uri = uris[index].trim();
      if (uri.isEmpty || !seen.add(uri)) return;
      ordered.add(uri);
    }

    addAt(centerIndex);
    for (var offset = 1; offset <= ahead; offset++) {
      addAt(centerIndex + offset);
    }
    for (var offset = 1; offset <= behind; offset++) {
      addAt(centerIndex - offset);
    }
    return ordered;
  }

  static Future<void> warmGalleryForSignedInUser({int limit = 32}) async {
    try {
      await FirebaseAppBootstrap.firebaseReady.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
      if (FirebaseAuth.instance.currentUser == null) return;
      final docs = await fetchActiveInspirationGalleryDocuments();
      final uris = <String>[];
      for (final doc in docs) {
        if (uris.length >= limit) break;
        final data = doc.data();
        final galleryUris = collectFirestoreImageUris(data);
        final hero = InspirationRepository.heroAndFallbackForGalleryTile(
          data,
          galleryUris,
        );
        final uri = hero.displayUri;
        if (uri.isEmpty) continue;
        uris.add(uri);
      }
      await warmUris(null, uris, limit: limit);
    } catch (_) {}
  }

  static Future<void> warmUris(
    BuildContext? context,
    Iterable<String> uris, {
    int limit = 24,
    double logicalTileSize = 180,
  }) async {
    final gs = <String>[];
    final dataUris = <String>[];
    final https = <String>[];

    for (final raw in uris) {
      if (gs.length + dataUris.length + https.length >= limit) break;
      final uri = raw.trim();
      if (uri.isEmpty) continue;
      if (isFirestoreDataImageUri(uri)) {
        dataUris.add(uri);
      } else if (uri.startsWith('gs://')) {
        gs.add(uri);
      } else if (uri.startsWith('http')) {
        https.add(uri);
      }
    }

    await Future.wait([
      FirestoreImageUriResolver.warmGsUris(gs, limit: limit),
      FirestoreDataUriBytesCache.warmDataUris(dataUris, limit: limit),
    ]);

    final networkUrls = <String>[...https];
    for (final raw in gs) {
      if (networkUrls.length >= limit) break;
      final url = await FirestoreImageUriResolver.resolveGsUri(raw);
      if (url != null && url.isNotEmpty) networkUrls.add(url);
    }

    final decodeSide = context != null && context.mounted
        ? (logicalTileSize * MediaQuery.devicePixelRatioOf(context))
              .round()
              .clamp(64, 512)
        : 540;
    await _warmNetworkDiskCache(
      networkUrls,
      limit: limit,
      context: context != null && context.mounted ? context : null,
      decodeSide: decodeSide,
    );
  }

  static Future<void> _warmNetworkDiskCache(
    Iterable<String> urls, {
    required int limit,
    BuildContext? context,
    int decodeSide = 540,
  }) async {
    final cache = DefaultCacheManager();
    final futures = <Future<void>>[];
    var count = 0;
    for (final raw in urls) {
      if (count >= limit) break;
      final url = raw.trim();
      if (!url.startsWith('http')) continue;
      count++;
      futures.add(
        cache
            .downloadFile(url)
            .then((_) {
              if (context != null && context.mounted) {
                precacheImage(
                  CachedNetworkImageProvider(
                    url,
                    maxWidth: decodeSide,
                    maxHeight: decodeSide,
                  ),
                  context,
                ).catchError((_) {});
              }
            })
            .catchError((_) {}),
      );
    }
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  static Future<void> warmWindow(
    BuildContext? context,
    List<String> uris, {
    required int centerIndex,
    int ahead = 2,
    int behind = 1,
    double logicalTileSize = 180,
  }) {
    final ordered = _orderedWindowUris(
      uris,
      centerIndex: centerIndex,
      ahead: ahead,
      behind: behind,
    );
    return warmUris(
      context,
      ordered,
      limit: ordered.length,
      logicalTileSize: logicalTileSize,
    );
  }
}

import 'package:app/core/images/firestore_data_uri_bytes_cache.dart';
import 'package:app/core/images/firestore_image_uri_resolver.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/services/firebase_initializer.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_data_source.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_session_repository.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Prefetch gallery thumbnails (gs:// resolve, base64 decode, HTTP disk cache).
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

  /// After Firebase init: fetch gallery docs once and warm first-row images (no [BuildContext]).
  static Future<void> warmGalleryForSignedInUser({int limit = 32}) async {
    try {
      // Phase 2.3: this is scheduled as a post-frame callback in `main()`,
      // which can fire before `Firebase.initializeApp()` resolves. Waiting
      // for `firebaseReady` eliminates the [core/no-app] race when reading
      // `FirebaseAuth.instance.currentUser`. The timeout guarantees we
      // never deadlock if the completer somehow never fires.
      await FirebaseInitializer.firebaseReady.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
      if (FirebaseAuth.instance.currentUser == null) return;
      final sources = await fetchActiveInspirationSources();
      final docs = [...sources.galleryDocs, ...sources.productDocs];
      final uris = <String>[];
      for (final doc in docs) {
        if (uris.length >= limit) break;
        final data = doc.data();
        final galleryUris = collectFirestoreImageUris(data);
        // FIX: prefer thumbnailUrl (~25 KB) over full-size imageUrl so the
        // startup warm doesn't burn mobile-data on images that the gallery
        // tiles never request.
        final hero = InspirationRepository.heroAndFallbackForGalleryTile(
          data,
          galleryUris,
        );
        final uri = hero.displayUri;
        if (uri.isEmpty) continue;
        uris.add(uri);
      }
      await warmUris(null, uris, limit: limit);
    } catch (_) {
      /* non-blocking */
    }
  }

  /// Warm thumbnails for visible gallery tiles.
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
      final u = raw.trim();
      if (u.isEmpty) continue;
      if (isFirestoreDataImageUri(u)) {
        dataUris.add(u);
      } else if (u.startsWith('gs://')) {
        gs.add(u);
      } else if (u.startsWith('http')) {
        https.add(u);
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

  /// Populates [CachedNetworkImage] / [DefaultCacheManager] without a [BuildContext].
  /// When [context] is set, also decodes into Flutter [ImageCache] via [precacheImage].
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
      final u = raw.trim();
      if (!u.startsWith('http')) continue;
      count++;
      futures.add(
        cache
            .downloadFile(u)
            .then((_) {
              if (context != null && context.mounted) {
                precacheImage(
                  CachedNetworkImageProvider(
                    u,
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

  /// Warm the current image plus a small window around it for fast swipes
  /// without downloading the entire gallery up front.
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

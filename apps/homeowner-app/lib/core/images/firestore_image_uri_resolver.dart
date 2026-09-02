<<<<<<< HEAD
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// In-memory cache for `gs://` → HTTPS download URLs (dedupes concurrent resolves).
class FirestoreImageUriResolver {
  FirestoreImageUriResolver._();

  static final Map<String, String> _gsToHttps = {};
  static final Map<String, Future<String?>> _gsInFlight = {};

  /// Returns an HTTPS URL suitable for [CachedNetworkImage], or null on failure.
  static Future<String?> resolveGsUri(String gsUri) {
    final key = gsUri.trim();
    if (key.isEmpty) return Future.value(null);

    final cached = _gsToHttps[key];
    if (cached != null) return Future.value(cached);

    final inflight = _gsInFlight[key];
    if (inflight != null) return inflight;

    final future = () async {
      final startedAt = DateTime.now();
      try {
        final url = await FirebaseStorage.instance
            .refFromURL(key)
            .getDownloadURL();
        _gsToHttps[key] = url;
        HomeownerLogger.repositoryLoadSuccess(
          feature: 'images',
          route: 'firestore_image_uri_resolver',
          operation: 'resolveGsUri',
          durationMs: DateTime.now().difference(startedAt).inMilliseconds,
          fields: <String, Object?>{'storageUri': key, 'cacheWrite': true},
        );
        return url;
      } catch (e, st) {
        HomeownerLogger.repositoryLoadError(
          feature: 'images',
          route: 'firestore_image_uri_resolver',
          operation: 'resolveGsUri',
          durationMs: DateTime.now().difference(startedAt).inMilliseconds,
          error: e,
          stackTrace: st,
          fields: <String, Object?>{'storageUri': key},
        );
        return null;
      } finally {
        _gsInFlight.remove(key);
      }
    }();

    _gsInFlight[key] = future;
    return future;
  }

  /// Resolves `gs://` to HTTPS; passes through `http(s)://`; returns null for other schemes.
  static Future<String?> resolveNetworkUri(String uri) async {
    final u = uri.trim();
    if (u.isEmpty) return null;
    if (u.startsWith('http')) return u;
    if (u.startsWith('gs://')) return resolveGsUri(u);
    return null;
  }

  /// Warm HTTPS URLs for many gallery rows (parallel, deduped).
  static Future<void> warmGsUris(
    Iterable<String> uris, {
    int limit = 40,
  }) async {
    final gs = <String>{};
    for (final raw in uris) {
      if (gs.length >= limit) break;
      final u = raw.trim();
      if (u.startsWith('gs://')) gs.add(u);
    }
    if (gs.isEmpty) return;
    await Future.wait(gs.map(resolveGsUri));
  }
}
=======
export 'package:get_estimates_media/get_estimates_media.dart'
    show FirestoreImageUriResolver;
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

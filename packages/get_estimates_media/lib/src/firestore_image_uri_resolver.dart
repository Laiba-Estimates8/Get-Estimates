import 'package:firebase_storage/firebase_storage.dart';

import 'media_cache_key.dart';
import 'media_telemetry.dart';

class FirestoreImageUriResolver {
  FirestoreImageUriResolver._();

  static final Map<String, String> _resolved = <String, String>{};
  static final Map<String, Future<String?>> _inFlight =
      <String, Future<String?>>{};

  static Future<String?> resolveGsUri(String gsUri) {
    final key = gsUri.trim();
    if (key.isEmpty) return Future<String?>.value();
    final cached = _resolved[key];
    if (cached != null) return Future<String?>.value(cached);
    final pending = _inFlight[key];
    if (pending != null) return pending;
    final future = () async {
      final started = Stopwatch()..start();
      try {
        final value = await FirebaseStorage.instance
            .refFromURL(key)
            .getDownloadURL();
        _resolved[key] = value;
        return value;
      } catch (_) {
        return null;
      } finally {
        _inFlight.remove(key);
        GetEstimatesMediaTelemetry.emit(
          MediaLoadMetric(
            stage: MediaLoadStage.storageUrlResolution,
            duration: started.elapsed,
            host: Uri.tryParse(key)?.host ?? '',
            redactedKey: redactedMediaKey(stableMediaCacheKey(key)),
          ),
        );
      }
    }();
    _inFlight[key] = future;
    return future;
  }

  static Future<String?> resolveNetworkUri(String uri) {
    final trimmed = uri.trim();
    if (trimmed.startsWith('http')) return Future<String?>.value(trimmed);
    if (trimmed.startsWith('gs://')) return resolveGsUri(trimmed);
    return Future<String?>.value();
  }

  static Future<void> warmGsUris(Iterable<String> uris, {int limit = 8}) =>
      Future.wait(
        uris
            .map((uri) => uri.trim())
            .where((uri) => uri.startsWith('gs://'))
            .toSet()
            .take(limit)
            .map(resolveGsUri),
      );
}

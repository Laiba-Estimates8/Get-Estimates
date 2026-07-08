import 'package:app/core/logging/fabricator_logger.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FirestoreImageUriResolver {
  FirestoreImageUriResolver._();

  static final Map<String, String> _gsToHttps = {};
  static final Map<String, Future<String?>> _gsInFlight = {};

  static Future<String?> resolveGsUri(String gsUri) {
    final key = gsUri.trim();
    if (key.isEmpty) return Future.value(null);

    final cached = _gsToHttps[key];
    if (cached != null) return Future.value(cached);

    final inflight = _gsInFlight[key];
    if (inflight != null) return inflight;

    final future = () async {
      try {
        final url = await FirebaseStorage.instance
            .refFromURL(key)
            .getDownloadURL();
        _gsToHttps[key] = url;
        return url;
      } catch (e) {
        FabricatorLogger.warning('firestore_image_resolve_failed', {
          'feature': 'gallery',
          'route': 'image_resolver',
          'storageUri': key,
          'errorType': e.runtimeType.toString(),
        }, error: e);
        return null;
      } finally {
        _gsInFlight.remove(key);
      }
    }();

    _gsInFlight[key] = future;
    return future;
  }

  static Future<String?> resolveNetworkUri(String uri) async {
    final value = uri.trim();
    if (value.isEmpty) return null;
    if (value.startsWith('http')) return value;
    if (value.startsWith('gs://')) return resolveGsUri(value);
    return null;
  }

  static Future<void> warmGsUris(
    Iterable<String> uris, {
    int limit = 40,
  }) async {
    final gs = <String>{};
    for (final raw in uris) {
      if (gs.length >= limit) break;
      final value = raw.trim();
      if (value.startsWith('gs://')) gs.add(value);
    }
    if (gs.isEmpty) return;
    await Future.wait(gs.map(resolveGsUri));
  }
}

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'firestore_data_uri_bytes_cache.dart';
import 'firestore_image_uri_resolver.dart';
import 'media_cache_key.dart';
import 'media_cache_manager.dart';

const double kLandscapePreviewAspectRatio = 4 / 3;
const double kSquarePreviewAspectRatio = 1;
const double kPortraitPreviewAspectRatio = 4 / 5;

final Map<String, double> _cache = <String, double>{};
final Map<String, Future<double>> _inFlight = <String, Future<double>>{};

Future<double> resolveFirestorePreviewAspectRatio(
  String uri, {
  String? fallbackUri,
}) {
  final key =
      '${stableMediaCacheKey(uri)}|${stableMediaCacheKey(fallbackUri ?? '')}';
  final cached = _cache[key];
  if (cached != null) return Future<double>.value(cached);
  final pending = _inFlight[key];
  if (pending != null) return pending;
  final future =
      () async {
        try {
          final primary = await _provider(uri);
          final primaryRatio = primary == null ? null : await _ratio(primary);
          if (primaryRatio != null) return primaryRatio.clamp(.05, 20.0);
          final fallback = await _provider(fallbackUri ?? '');
          final fallbackRatio = fallback == null
              ? null
              : await _ratio(fallback);
          return (fallbackRatio ?? kLandscapePreviewAspectRatio).clamp(
            .05,
            20.0,
          );
        } finally {
          _inFlight.remove(key);
        }
      }().then((value) {
        _cache[key] = value;
        return value;
      });
  _inFlight[key] = future;
  return future;
}

Future<ImageProvider?> _provider(String raw) async {
  final uri = raw.trim();
  if (uri.isEmpty) return null;
  if (uri.startsWith('data:image/')) {
    final bytes = await FirestoreDataUriBytesCache.bytesFor(uri);
    return bytes == null ? null : MemoryImage(bytes);
  }
  if (uri.startsWith('gs://')) {
    final resolved = await FirestoreImageUriResolver.resolveGsUri(uri);
    if (resolved == null) return null;
    return CachedNetworkImageProvider(
      resolved,
      cacheKey: stableMediaCacheKey(uri),
      cacheManager: GetEstimatesMediaCacheManager.instance,
    );
  }
  if (uri.startsWith('http')) {
    return CachedNetworkImageProvider(
      uri,
      cacheKey: stableMediaCacheKey(uri),
      cacheManager: GetEstimatesMediaCacheManager.instance,
    );
  }
  return AssetImage(uri);
}

Future<double?> _ratio(ImageProvider provider) {
  final completer = Completer<double?>();
  final stream = provider.resolve(const ImageConfiguration());
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      final width = info.image.width;
      final height = info.image.height;
      completer.complete(width > 0 && height > 0 ? width / height : null);
    },
    onError: (_, _) {
      stream.removeListener(listener);
      completer.complete(null);
    },
  );
  stream.addListener(listener);
  return completer.future;
}

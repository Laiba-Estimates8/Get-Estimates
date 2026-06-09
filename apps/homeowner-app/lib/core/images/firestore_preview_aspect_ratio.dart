import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/images/firestore_data_uri_bytes_cache.dart';
import 'package:app/core/images/firestore_image_uri_resolver.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

const double kLandscapePreviewAspectRatio = 4 / 3;
const double kSquarePreviewAspectRatio = 4 / 4;
const double kPortraitPreviewAspectRatio = 4 / 5;

final Map<String, double> _previewAspectRatioCache = <String, double>{};
final Map<String, Future<double>> _previewAspectRatioInFlight =
    <String, Future<double>>{};

Future<double> resolveFirestorePreviewAspectRatio(
  String uri, {
  String? fallbackUri,
}) {
  final trimmed = uri.trim();
  final fallback = fallbackUri?.trim() ?? '';
  final cacheKey = '$trimmed|$fallback';
  final cached = _previewAspectRatioCache[cacheKey];
  if (cached != null) return Future<double>.value(cached);

  final inflight = _previewAspectRatioInFlight[cacheKey];
  if (inflight != null) return inflight;

  final future = () async {
    try {
      final resolved =
          await _resolveIntrinsicAspectRatio(trimmed, fallbackUri: fallback);
      final ratio = _closestPreviewAspectRatio(
        resolved ?? kLandscapePreviewAspectRatio,
      );
      _previewAspectRatioCache[cacheKey] = ratio;
      return ratio;
    } finally {
      _previewAspectRatioInFlight.remove(cacheKey);
    }
  }();

  _previewAspectRatioInFlight[cacheKey] = future;
  return future;
}

double _closestPreviewAspectRatio(double sourceAspectRatio) {
  final candidates = <double>[
    kLandscapePreviewAspectRatio,
    kSquarePreviewAspectRatio,
    kPortraitPreviewAspectRatio,
  ];
  var best = candidates.first;
  var bestDelta = (sourceAspectRatio - best).abs();
  for (final candidate in candidates.skip(1)) {
    final delta = (sourceAspectRatio - candidate).abs();
    if (delta < bestDelta) {
      best = candidate;
      bestDelta = delta;
    }
  }
  return best;
}

Future<double?> _resolveIntrinsicAspectRatio(
  String uri, {
  String? fallbackUri,
}) async {
  final provider = await _resolveImageProvider(uri);
  if (provider != null) {
    final ratio = await _resolveAspectRatioFromProvider(provider);
    if (ratio != null && ratio > 0) return ratio;
  }

  final fallback = fallbackUri?.trim() ?? '';
  if (fallback.isNotEmpty && fallback != uri.trim()) {
    final fallbackProvider = await _resolveImageProvider(fallback);
    if (fallbackProvider == null) return null;
    return _resolveAspectRatioFromProvider(fallbackProvider);
  }
  return null;
}

Future<ImageProvider?> _resolveImageProvider(String uri) async {
  final trimmed = uri.trim();
  if (trimmed.isEmpty) return null;

  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return CachedNetworkImageProvider(
      trimmed,
      headers: const {'Accept': 'image/*'},
    );
  }

  if (trimmed.startsWith('gs://')) {
    final resolved = await FirestoreImageUriResolver.resolveGsUri(trimmed);
    if (resolved == null || resolved.isEmpty) return null;
    return CachedNetworkImageProvider(
      resolved,
      headers: const {'Accept': 'image/*'},
    );
  }

  if (trimmed.startsWith('data:image/')) {
    final Uint8List? bytes = await FirestoreDataUriBytesCache.bytesFor(trimmed);
    if (bytes == null || bytes.isEmpty) return null;
    return MemoryImage(bytes);
  }

  return AssetImage(trimmed);
}

Future<double?> _resolveAspectRatioFromProvider(ImageProvider provider) async {
  final completer = Completer<double?>();
  final stream = provider.resolve(const ImageConfiguration());
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (ImageInfo info, bool synchronousCall) {
      final width = info.image.width;
      final height = info.image.height;
      stream.removeListener(listener);
      if (!completer.isCompleted && width > 0 && height > 0) {
        completer.complete(width / height);
      }
    },
    onError: (Object error, StackTrace? stackTrace) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.complete(null);
    },
  );
  stream.addListener(listener);
  return completer.future;
}

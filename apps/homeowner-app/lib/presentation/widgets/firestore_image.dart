import 'dart:convert';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// True if [s] is a data-URI image (Firestore `imageCode` / embedded base64).
bool isFirestoreDataImageUri(String s) {
  final t = s.trim();
  return t.startsWith('data:image/') && t.contains('base64,');
}

/// Prefer Firestore `imageCode`, then common URL fields (https or data URI).
String? resolveFirestoreImageUri(Map<String, dynamic>? data) {
  if (data == null) return null;
  final code = (data['imageCode'] ?? '').toString().trim();
  if (code.isNotEmpty) return code;
  for (final key in [
    'imageUrl',
    'photoUrl',
    'thumbnailUrl',
    'url',
    'image',
    'src',
    'previewUrl',
  ]) {
    final v = (data[key] ?? '').toString().trim();
    if (v.isNotEmpty) return v;
  }
  return null;
}

Uint8List? _decodeDataUriToBytes(String dataUri) {
  final i = dataUri.indexOf('base64,');
  if (i == -1) return null;
  try {
    return Uint8List.fromList(base64Decode(dataUri.substring(i + 7)));
  } catch (_) {
    return null;
  }
}

/// Physical pixel sizes for the image *decode* cache, capped to avoid huge bitmaps.
/// [width]/[height] are logical (dp); when both null, uses a screen-based fallback.
(int? cacheWidth, int? cacheHeight) _decodeCachePixelDimensions(
  BuildContext context, {
  required double? width,
  required double? height,
}) {
  final dpr = MediaQuery.devicePixelRatioOf(context);
  const int maxSide = 4096;

  int toPx(double logical) =>
      (logical * dpr).round().clamp(1, maxSide);

  if (width != null &&
      width.isFinite &&
      width > 0 &&
      height != null &&
      height.isFinite &&
      height > 0) {
    return (toPx(width), toPx(height));
  }
  if (width != null && width.isFinite && width > 0) {
    return (toPx(width), null);
  }
  if (height != null && height.isFinite && height > 0) {
    return (null, toPx(height));
  }
  // No layout hints: cap decode to ~800 logical px on the shorter screen side.
  final s = MediaQuery.sizeOf(context);
  final maxLogical = math.min(800.0, math.max(s.width, s.height) * 0.85);
  final side = toPx(maxLogical);
  return (side, side);
}

Widget _defaultNetworkLoading() {
  return const Center(
    child: SizedBox(
      width: 28,
      height: 28,
      child: CircularProgressIndicator(strokeWidth: 2.5),
    ),
  );
}

/// Renders a Firestore-stored image: data-URI base64 ([imageCode]) or network URL.
///
/// For `http(s)` URLs, uses disk/memory cache via [CachedNetworkImage]. While the
/// image is loading, [progressPlaceholder] is shown — **not** [placeholder], so a
/// generic “hero” asset is not mistaken for the real image.
class FirestoreImage extends StatelessWidget {
  const FirestoreImage({
    super.key,
    required this.uri,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.progressPlaceholder,
    this.fadeInDuration = const Duration(milliseconds: 180),
    this.fadeOutDuration = Duration.zero,
  });

  final String? uri;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;

  /// Shown while a remote image is loading (defaults to a small progress ring).
  final Widget? progressPlaceholder;

  /// Fades in the cached image when it appears. Use [Duration.zero] in scroll
  /// surfaces to avoid extra compositor work.
  final Duration fadeInDuration;
  final Duration fadeOutDuration;

  @override
  Widget build(BuildContext context) {
    final u = uri?.trim() ?? '';
    if (u.isEmpty) {
      return placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Center(child: Icon(Icons.image_not_supported_outlined)),
          );
    }
    final (memW, memH) = _decodeCachePixelDimensions(
      context,
      width: width,
      height: height,
    );
    if (isFirestoreDataImageUri(u)) {
      final bytes = _decodeDataUriToBytes(u);
      if (bytes != null && bytes.isNotEmpty) {
        return Image.memory(
          bytes,
          fit: fit,
          width: width,
          height: height,
          cacheWidth: memW,
          cacheHeight: memH,
          gaplessPlayback: true,
        );
      }
      return placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image_outlined),
          );
    }
    if (u.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: u,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: memW,
        memCacheHeight: memH,
        httpHeaders: const {
          'Accept': 'image/*',
        },
        fadeInDuration: fadeInDuration,
        fadeOutDuration: fadeOutDuration,
        placeholder: (context, url) =>
            progressPlaceholder ?? _defaultNetworkLoading(),
        errorWidget: (context, url, error) => placeholder ??
            ColoredBox(
              color: Colors.grey.shade200,
              child: const Icon(Icons.broken_image_outlined),
            ),
      );
    }
    return Image.network(
      u,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: memW,
      cacheHeight: memH,
      headers: const {
        'Accept': 'image/*',
      },
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return progressPlaceholder ?? _defaultNetworkLoading();
      },
      errorBuilder: (context, error, stack) => placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image_outlined),
          ),
    );
  }
}

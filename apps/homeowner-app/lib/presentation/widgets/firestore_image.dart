import 'dart:convert';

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
  });

  final String? uri;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;

  /// Shown while a remote image is loading (defaults to a small progress ring).
  final Widget? progressPlaceholder;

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
    if (isFirestoreDataImageUri(u)) {
      final bytes = _decodeDataUriToBytes(u);
      if (bytes != null && bytes.isNotEmpty) {
        return Image.memory(
          bytes,
          fit: fit,
          width: width,
          height: height,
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
        httpHeaders: const {
          'Accept': 'image/*',
        },
        fadeInDuration: const Duration(milliseconds: 180),
        fadeOutDuration: Duration.zero,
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

import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import 'firestore_image.dart';
import 'inspiration_gallery_cache.dart';

/// Masonry-style gallery tile: optional instant preview (`imageCode` / thumbnail),
/// then [CachedNetworkImage] for the full Storage URL with disk cache + decode caps.
class InspirationGalleryGridImage extends StatelessWidget {
  const InspirationGalleryGridImage({
    super.key,
    this.previewUri,
    this.fullImageUrl,
    required this.memCacheWidth,
    required this.memCacheHeight,
    this.fit = BoxFit.cover,
  });

  /// Data URI (`imageCode`) or small HTTPS thumbnail.
  final String? previewUri;

  /// Full-resolution HTTPS URL (Firebase Storage).
  final String? fullImageUrl;

  /// Decode / GPU cache size in **pixels** (logical × devicePixelRatio).
  final int memCacheWidth;
  final int memCacheHeight;

  final BoxFit fit;

  static Widget _shimmerBox() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE5E7EB),
      highlightColor: const Color(0xFFF3F4F6),
      period: const Duration(milliseconds: 1200),
      child: Container(color: const Color(0xFFE5E7EB)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = previewUri?.trim() ?? '';
    final full = fullImageUrl?.trim() ?? '';
    final hasFull = full.isNotEmpty && _isHttpUrl(full);
    final hasPreview = preview.isNotEmpty;

    if (!hasFull && !hasPreview) {
      return const ColoredBox(color: Color(0xFFE5E7EB));
    }

    // Only embedded / legacy: no network layer.
    if (!hasFull && hasPreview && isFirestoreDataImageUri(preview)) {
      return _DataUriPreview(
        dataUri: preview,
        fit: fit,
        memCacheWidth: memCacheWidth,
        memCacheHeight: memCacheHeight,
      );
    }

    if (!hasFull && hasPreview && _isHttpUrl(preview)) {
      return CachedNetworkImage(
        imageUrl: preview,
        fit: fit,
        cacheManager: inspirationGalleryImageCacheManager,
        memCacheWidth: memCacheWidth,
        memCacheHeight: memCacheHeight,
        fadeInDuration: const Duration(milliseconds: 150),
        progressIndicatorBuilder: (context, url, progress) => _shimmerBox(),
        errorWidget: (context, url, error) => const ColoredBox(
          color: Color(0xFFE5E7EB),
          child: Center(
            child: Icon(Icons.broken_image_outlined, color: Color(0xFF9CA3AF)),
          ),
        ),
        httpHeaders: const {'Accept': 'image/*'},
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasPreview) _PreviewLayer(
          uri: preview,
          fit: fit,
          memCacheWidth: memCacheWidth,
          memCacheHeight: memCacheHeight,
        )
        else
          _shimmerBox(),
        if (hasFull)
          CachedNetworkImage(
            imageUrl: full,
            fit: fit,
            cacheManager: inspirationGalleryImageCacheManager,
            memCacheWidth: memCacheWidth,
            memCacheHeight: memCacheHeight,
            fadeInDuration: const Duration(milliseconds: 220),
            fadeOutDuration: Duration.zero,
            placeholder: (context, url) => const SizedBox.shrink(),
            progressIndicatorBuilder: (context, url, progress) =>
                const SizedBox.shrink(),
            errorWidget: (context, url, error) => const SizedBox.shrink(),
            httpHeaders: const {'Accept': 'image/*'},
          ),
      ],
    );
  }
}

bool _isHttpUrl(String v) {
  return v.startsWith('http://') ||
      v.startsWith('https://') ||
      v.startsWith('//');
}

class _DataUriPreview extends StatelessWidget {
  const _DataUriPreview({
    required this.dataUri,
    required this.fit,
    required this.memCacheWidth,
    required this.memCacheHeight,
  });

  final String dataUri;
  final BoxFit fit;
  final int memCacheWidth;
  final int memCacheHeight;

  @override
  Widget build(BuildContext context) {
    final bytes = _decodeDataUriToBytes(dataUri);
    if (bytes == null || bytes.isEmpty) {
      return const ColoredBox(color: Color(0xFFE5E7EB));
    }
    return Image.memory(
      bytes,
      fit: fit,
      gaplessPlayback: true,
      filterQuality: FilterQuality.low,
      cacheWidth: memCacheWidth,
      cacheHeight: memCacheHeight,
    );
  }
}

class _PreviewLayer extends StatelessWidget {
  const _PreviewLayer({
    required this.uri,
    required this.fit,
    required this.memCacheWidth,
    required this.memCacheHeight,
  });

  final String uri;
  final BoxFit fit;
  final int memCacheWidth;
  final int memCacheHeight;

  @override
  Widget build(BuildContext context) {
    if (isFirestoreDataImageUri(uri)) {
      return _DataUriPreview(
        dataUri: uri,
        fit: fit,
        memCacheWidth: memCacheWidth,
        memCacheHeight: memCacheHeight,
      );
    }
    if (_isHttpUrl(uri)) {
      return CachedNetworkImage(
        imageUrl: uri,
        fit: fit,
        cacheManager: inspirationGalleryImageCacheManager,
        memCacheWidth: (memCacheWidth / 2).clamp(80, memCacheWidth).round(),
        memCacheHeight: (memCacheHeight / 2).clamp(80, memCacheHeight).round(),
        fadeInDuration: Duration.zero,
        placeholder: (context, url) => InspirationGalleryGridImage._shimmerBox(),
        progressIndicatorBuilder: (context, url, progress) =>
            InspirationGalleryGridImage._shimmerBox(),
        errorWidget: (context, url, error) =>
            const ColoredBox(color: Color(0xFFE5E7EB)),
        httpHeaders: const {'Accept': 'image/*'},
      );
    }
    return const ColoredBox(color: Color(0xFFE5E7EB));
  }
}

Uint8List? _decodeDataUriToBytes(String dataUri) {
  final i = dataUri.indexOf('base64,');
  if (i == -1) return null;
  try {
    return Uint8List.fromList(
      base64Decode(dataUri.substring(i + 7)),
    );
  } catch (_) {
    return null;
  }
}

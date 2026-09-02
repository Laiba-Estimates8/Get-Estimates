<<<<<<< HEAD
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app/core/images/firestore_data_uri_bytes_cache.dart';
import 'package:app/core/images/firestore_image_uri_resolver.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

export 'package:app/core/images/firestore_image_uris.dart';

(int? cacheWidth, int? cacheHeight) _decodeCachePixelDimensions(
  BuildContext context, {
  required double? width,
  required double? height,
}) {
  final dpr = MediaQuery.devicePixelRatioOf(context);
  const int maxSide = 4096;
  int toPx(double logical) => (logical * dpr).round().clamp(1, maxSide);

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
  final size = MediaQuery.sizeOf(context);
  final maxLogical = math.min(800.0, math.max(size.width, size.height) * 0.85);
  final side = toPx(maxLogical);
  return (side, side);
}

Widget _defaultNetworkLoading() => const Center(
  child: SizedBox(
    width: 28,
    height: 28,
    child: CircularProgressIndicator(strokeWidth: 2.5),
  ),
);

const String _kDefaultImagePlaceholderAsset =
    'assets/images/placeholder_image.png';

Widget _defaultImagePlaceholder({
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) => Image.asset(
  _kDefaultImagePlaceholderAsset,
  width: width,
  height: height,
  fit: fit,
);

class _GsUriImage extends StatefulWidget {
  const _GsUriImage({
    required this.gsUri,
    required this.fit,
    this.width,
    this.height,
    this.placeholder,
    this.progressPlaceholder,
    this.fadeInDuration = const Duration(milliseconds: 180),
    this.memW,
    this.memH,
  });

  final String gsUri;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? progressPlaceholder;
  final Duration fadeInDuration;
  final int? memW;
  final int? memH;

  @override
  State<_GsUriImage> createState() => _GsUriImageState();
}

class _GsUriImageState extends State<_GsUriImage> {
  String? _httpsUrl;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(_GsUriImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gsUri != widget.gsUri) {
      setState(() {
        _httpsUrl = null;
        _failed = false;
      });
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final url = await FirestoreImageUriResolver.resolveGsUri(widget.gsUri);
    if (!mounted) return;
    if (url == null || url.isEmpty) {
      setState(() => _failed = true);
      return;
    }
    setState(() => _httpsUrl = url);
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return widget.placeholder ??
          _defaultImagePlaceholder(
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
          );
    }
    if (_httpsUrl == null) {
      return widget.progressPlaceholder ?? _defaultNetworkLoading();
    }
    return CachedNetworkImage(
      imageUrl: _httpsUrl!,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      memCacheWidth: widget.memW,
      memCacheHeight: widget.memH,
      httpHeaders: const {'Accept': 'image/*'},
      fadeInDuration: widget.fadeInDuration,
      fadeOutDuration: Duration.zero,
      placeholder: (context, url) =>
          widget.progressPlaceholder ?? _defaultNetworkLoading(),
      errorWidget: (context, url, error) =>
          widget.placeholder ??
          _defaultImagePlaceholder(
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
          ),
    );
  }
}

class _DataUriImage extends StatefulWidget {
  const _DataUriImage({
    required this.uri,
    required this.fit,
    this.width,
    this.height,
    this.placeholder,
    this.memW,
    this.memH,
  });

  final String uri;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final int? memW;
  final int? memH;

  @override
  State<_DataUriImage> createState() => _DataUriImageState();
}

class _DataUriImageState extends State<_DataUriImage> {
  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(_DataUriImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uri != widget.uri) {
      setState(() {
        _bytes = null;
        _failed = false;
      });
      _decode();
    }
  }

  Future<void> _decode() async {
    try {
      final bytes = await FirestoreDataUriBytesCache.bytesFor(widget.uri);
      if (!mounted) return;
      if (bytes != null && bytes.isNotEmpty) {
        setState(() => _bytes = bytes);
      } else {
        setState(() => _failed = true);
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return widget.placeholder ??
          _defaultImagePlaceholder(
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
          );
    }
    if (_bytes == null) {
      return widget.placeholder ??
          _defaultImagePlaceholder(
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
          );
    }
    return Image.memory(
      _bytes!,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      cacheWidth: widget.memW,
      cacheHeight: widget.memH,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) =>
          widget.placeholder ??
          _defaultImagePlaceholder(
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
          ),
    );
  }
}

class FirestoreImage extends StatelessWidget {
  const FirestoreImage({
    super.key,
    required this.uri,
    this.fallbackUri,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.progressPlaceholder,
    this.memCacheWidth,
    this.memCacheHeight,
    this.fadeInDuration = const Duration(milliseconds: 180),
  });

  final String uri;
  final String? fallbackUri;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? progressPlaceholder;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final Duration fadeInDuration;

  @override
  Widget build(BuildContext context) {
    final trimmed = uri.trim();
    if (trimmed.isEmpty) {
      return placeholder ??
          _defaultImagePlaceholder(width: width, height: height, fit: fit);
    }

    final (computedWidth, computedHeight) = _decodeCachePixelDimensions(
      context,
      width: width,
      height: height,
    );
    final memW = memCacheWidth ?? computedWidth;
    final memH = memCacheHeight ?? computedHeight;

    if (isFirestoreDataImageUri(trimmed)) {
      return _DataUriImage(
        uri: trimmed,
        fit: fit,
        width: width,
        height: height,
        placeholder: placeholder,
        memW: memW,
        memH: memH,
      );
    }

    if (trimmed.startsWith('gs://')) {
      return _GsUriImage(
        gsUri: trimmed,
        fit: fit,
        width: width,
        height: height,
        placeholder: placeholder,
        progressPlaceholder: progressPlaceholder,
        fadeInDuration: fadeInDuration,
        memW: memW,
        memH: memH,
      );
    }

    if (trimmed.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: trimmed,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: memW,
        memCacheHeight: memH,
        httpHeaders: const {'Accept': 'image/*'},
        fadeInDuration: fadeInDuration,
        fadeOutDuration: Duration.zero,
        placeholder: (context, url) =>
            progressPlaceholder ?? _defaultNetworkLoading(),
        errorWidget: (context, url, error) {
          final fallback = fallbackUri?.trim() ?? '';
          if (fallback.startsWith('http') && fallback != trimmed) {
            return CachedNetworkImage(
              imageUrl: fallback,
              fit: fit,
              width: width,
              height: height,
              memCacheWidth: memW,
              memCacheHeight: memH,
              fadeInDuration: fadeInDuration,
              fadeOutDuration: Duration.zero,
              errorWidget: (_, _, _) =>
                  placeholder ??
                  _defaultImagePlaceholder(
                    width: width,
                    height: height,
                    fit: fit,
                  ),
            );
          }
          return placeholder ??
              _defaultImagePlaceholder(width: width, height: height, fit: fit);
        },
      );
    }

    return placeholder ??
        _defaultImagePlaceholder(width: width, height: height, fit: fit);
  }
}
=======
export 'package:get_estimates_media/get_estimates_media.dart'
    show
        FirestoreImage,
        collectFirestoreImageUris,
        isFirestoreDataImageUri,
        isFirestoreResizedThumbnailUri,
        resolveFirestoreImageUri;
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

import 'dart:convert';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_storage/firebase_storage.dart';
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

/// Decode a data-URI to raw bytes. Top-level so it can run in a compute isolate.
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
  if (width != null && width.isFinite && width > 0) return (toPx(width), null);
  if (height != null && height.isFinite && height > 0) return (null, toPx(height));
  // Fallback: cap to ~800 logical px so we don't decode a 2 MB tile at full res.
  final s = MediaQuery.sizeOf(context);
  final maxLogical = math.min(800.0, math.max(s.width, s.height) * 0.85);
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

// ─── gs:// resolver ───────────────────────────────────────────────────────────

/// Resolves a `gs://` URL to an https download URL, then renders it via
/// [CachedNetworkImage] so it benefits from disk/memory caching.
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
  void didUpdateWidget(_GsUriImage old) {
    super.didUpdateWidget(old);
    if (old.gsUri != widget.gsUri) {
      setState(() {
        _httpsUrl = null;
        _failed = false;
      });
      _resolve();
    }
  }

  Future<void> _resolve() async {
    try {
      final ref = FirebaseStorage.instance.refFromURL(widget.gsUri);
      final url = await ref.getDownloadURL();
      if (mounted) setState(() => _httpsUrl = url);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return widget.placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image_outlined),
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
      placeholder: (_, url) =>
          widget.progressPlaceholder ?? _defaultNetworkLoading(),
      errorWidget: (_, url, err) =>
          widget.placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image_outlined),
          ),
    );
  }
}

// ─── async base64 renderer ────────────────────────────────────────────────────

/// Decodes a base64 data-URI in a background isolate so the UI thread stays
/// responsive, then renders the result as [Image.memory].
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
  void didUpdateWidget(_DataUriImage old) {
    super.didUpdateWidget(old);
    if (old.uri != widget.uri) {
      setState(() {
        _bytes = null;
        _failed = false;
      });
      _decode();
    }
  }

  Future<void> _decode() async {
    try {
      final bytes = await compute(_decodeDataUriToBytes, widget.uri);
      if (mounted) {
        if (bytes != null && bytes.isNotEmpty) {
          setState(() => _bytes = bytes);
        } else {
          setState(() => _failed = true);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return widget.placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image_outlined),
          );
    }
    if (_bytes == null) {
      return widget.placeholder ??
          ColoredBox(color: Colors.grey.shade200);
    }
    return Image.memory(
      _bytes!,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      cacheWidth: widget.memW,
      cacheHeight: widget.memH,
      gaplessPlayback: true,
    );
  }
}

// ─── main widget ──────────────────────────────────────────────────────────────

/// Renders a Firestore-stored image: data-URI base64 ([imageCode]), `gs://`,
/// or `https` URL. Uses [CachedNetworkImage] for network URLs and decodes
/// base64 off the UI thread via [compute].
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

  /// Shown while a remote image is loading.
  final Widget? progressPlaceholder;

  final Duration fadeInDuration;
  final Duration fadeOutDuration;

  @override
  Widget build(BuildContext context) {
    final u = uri?.trim() ?? '';
    if (u.isEmpty) {
      return placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Center(
              child: Icon(Icons.image_not_supported_outlined),
            ),
          );
    }

    final (memW, memH) = _decodeCachePixelDimensions(
      context,
      width: width,
      height: height,
    );

    // ── base64 data-URI ──────────────────────────────────────────────────────
    if (isFirestoreDataImageUri(u)) {
      return _DataUriImage(
        uri: u,
        fit: fit,
        width: width,
        height: height,
        placeholder: placeholder,
        memW: memW,
        memH: memH,
      );
    }

    // ── Firebase Storage gs:// ────────────────────────────────────────────────
    if (u.startsWith('gs://')) {
      return _GsUriImage(
        gsUri: u,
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

    // ── https / http URL ─────────────────────────────────────────────────────
    if (u.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: u,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: memW,
        memCacheHeight: memH,
        httpHeaders: const {'Accept': 'image/*'},
        fadeInDuration: fadeInDuration,
        fadeOutDuration: fadeOutDuration,
        placeholder: (_, url) =>
            progressPlaceholder ?? _defaultNetworkLoading(),
        errorWidget: (_, url, err) =>
            placeholder ??
            ColoredBox(
              color: Colors.grey.shade200,
              child: const Icon(Icons.broken_image_outlined),
            ),
      );
    }

    // ── unrecognised scheme (fallback) ────────────────────────────────────────
    return Image.network(
      u,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: memW,
      cacheHeight: memH,
      headers: const {'Accept': 'image/*'},
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return progressPlaceholder ?? _defaultNetworkLoading();
      },
      errorBuilder: (_, url, err) =>
          placeholder ??
          ColoredBox(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image_outlined),
          ),
    );
  }
}

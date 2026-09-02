import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'firestore_data_uri_bytes_cache.dart';
import 'firestore_image_uri_resolver.dart';
import 'firestore_image_uris.dart';
import 'media_cache_key.dart';
import 'media_cache_manager.dart';
import 'media_telemetry.dart';

const String _defaultPlaceholderAsset = 'assets/images/placeholder_image.png';

(int? width, int? height) _decodeDimensions(
  BuildContext context, {
  double? width,
  double? height,
}) {
  final dpr = MediaQuery.devicePixelRatioOf(context);
  int pixels(double logical) => (logical * dpr).round().clamp(1, 4096);
  if (width != null && width.isFinite && width > 0) {
    if (height != null && height.isFinite && height > 0) {
      return (pixels(width), pixels(height));
    }
    return (pixels(width), null);
  }
  if (height != null && height.isFinite && height > 0) {
    return (null, pixels(height));
  }
  final size = MediaQuery.sizeOf(context);
  final logical = math.min(800.0, math.max(size.width, size.height) * .85);
  final side = pixels(logical);
  return (side, side);
}

Widget _loading() => const Center(
  child: SizedBox(
    width: 28,
    height: 28,
    child: CircularProgressIndicator(strokeWidth: 2.5),
  ),
);

Widget _fallback(double? width, double? height, BoxFit fit) => Image.asset(
  _defaultPlaceholderAsset,
  width: width,
  height: height,
  fit: fit,
);

class FirestoreImage extends StatelessWidget {
  const FirestoreImage({
    super.key,
    required this.uri,
    this.fallbackUri,
    this.contentVersion = '',
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.progressPlaceholder,
    this.memCacheWidth,
    this.memCacheHeight,
    this.fadeInDuration = const Duration(milliseconds: 180),
    this.fadeOutDuration = Duration.zero,
    this.cacheManager,
  });

  final String? uri;
  final String? fallbackUri;
  final String contentVersion;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? progressPlaceholder;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final Duration fadeInDuration;
  final Duration fadeOutDuration;
  final BaseCacheManager? cacheManager;

  @override
  Widget build(BuildContext context) {
    final value = uri?.trim() ?? '';
    if (value.isEmpty) {
      return placeholder ?? _fallback(width, height, fit);
    }
    final computed = _decodeDimensions(context, width: width, height: height);
    final decodeWidth = memCacheWidth ?? computed.$1;
    final decodeHeight = memCacheHeight ?? computed.$2;

    if (isFirestoreDataImageUri(value)) {
      return _DataUriImage(
        uri: value,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: decodeWidth,
        cacheHeight: decodeHeight,
        placeholder: placeholder,
      );
    }
    if (value.startsWith('gs://')) {
      return _GsImage(
        uri: value,
        fallbackUri: fallbackUri,
        contentVersion: contentVersion,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: decodeWidth,
        cacheHeight: decodeHeight,
        placeholder: placeholder,
        progressPlaceholder: progressPlaceholder,
        fadeInDuration: fadeInDuration,
        fadeOutDuration: fadeOutDuration,
        cacheManager: cacheManager,
      );
    }
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return _NetworkImage(
        url: value,
        sourceUri: value,
        fallbackUri: fallbackUri,
        contentVersion: contentVersion,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: decodeWidth,
        cacheHeight: decodeHeight,
        placeholder: placeholder,
        progressPlaceholder: progressPlaceholder,
        fadeInDuration: fadeInDuration,
        fadeOutDuration: fadeOutDuration,
        cacheManager: cacheManager,
      );
    }
    return Image.asset(value, width: width, height: height, fit: fit);
  }
}

class _NetworkImage extends StatefulWidget {
  const _NetworkImage({
    required this.url,
    required this.sourceUri,
    required this.fallbackUri,
    required this.contentVersion,
    required this.fit,
    required this.width,
    required this.height,
    required this.cacheWidth,
    required this.cacheHeight,
    required this.placeholder,
    required this.progressPlaceholder,
    required this.fadeInDuration,
    required this.fadeOutDuration,
    required this.cacheManager,
  });

  final String url;
  final String sourceUri;
  final String? fallbackUri;
  final String contentVersion;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? cacheWidth;
  final int? cacheHeight;
  final Widget? placeholder;
  final Widget? progressPlaceholder;
  final Duration fadeInDuration;
  final Duration fadeOutDuration;
  final BaseCacheManager? cacheManager;

  @override
  State<_NetworkImage> createState() => _NetworkImageState();
}

class _NetworkImageState extends State<_NetworkImage> {
  late Stopwatch _renderTimer;
  bool _reportedFirstFrame = false;
  bool _purgedFailedCacheEntry = false;

  @override
  void initState() {
    super.initState();
    _renderTimer = Stopwatch()..start();
  }

  @override
  void didUpdateWidget(covariant _NetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceUri != widget.sourceUri ||
        oldWidget.contentVersion != widget.contentVersion) {
      _renderTimer = Stopwatch()..start();
      _reportedFirstFrame = false;
      _purgedFailedCacheEntry = false;
    }
  }

  void _reportFirstFrame() {
    if (_reportedFirstFrame) return;
    _reportedFirstFrame = true;
    final key = stableMediaCacheKey(
      widget.sourceUri,
      contentVersion: widget.contentVersion,
    );
    GetEstimatesMediaTelemetry.emit(
      MediaLoadMetric(
        stage: MediaLoadStage.firstFrame,
        duration: _renderTimer.elapsed,
        host: Uri.tryParse(widget.url)?.host ?? '',
        redactedKey: redactedMediaKey(key),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final key = stableMediaCacheKey(
      widget.sourceUri,
      contentVersion: widget.contentVersion,
    );
    final manager =
        widget.cacheManager ?? GetEstimatesMediaCacheManager.instance;
    return CachedNetworkImage(
      imageUrl: widget.url,
      cacheKey: key,
      cacheManager: manager,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      memCacheWidth: widget.cacheWidth,
      memCacheHeight: widget.cacheHeight,
      httpHeaders: const <String, String>{'Accept': 'image/*'},
      fadeInDuration: widget.fadeInDuration,
      fadeOutDuration: widget.fadeOutDuration,
      imageBuilder: (context, provider) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _reportFirstFrame(),
        );
        return Image(
          image: provider,
          fit: widget.fit,
          width: widget.width,
          height: widget.height,
          gaplessPlayback: true,
        );
      },
      placeholder: (_, _) => widget.progressPlaceholder ?? _loading(),
      errorWidget: (_, _, _) {
        if (!_purgedFailedCacheEntry) {
          _purgedFailedCacheEntry = true;
          unawaited(manager.removeFile(key));
        }
        final fallback = widget.fallbackUri?.trim() ?? '';
        if (fallback.isNotEmpty && fallback != widget.sourceUri) {
          return FirestoreImage(
            uri: fallback,
            contentVersion: widget.contentVersion,
            fit: widget.fit,
            width: widget.width,
            height: widget.height,
            memCacheWidth: widget.cacheWidth,
            memCacheHeight: widget.cacheHeight,
            placeholder: widget.placeholder,
            progressPlaceholder: widget.progressPlaceholder,
            fadeInDuration: widget.fadeInDuration,
            cacheManager: manager,
          );
        }
        return widget.placeholder ??
            _fallback(widget.width, widget.height, widget.fit);
      },
    );
  }
}

class _GsImage extends StatefulWidget {
  const _GsImage({
    required this.uri,
    required this.fallbackUri,
    required this.contentVersion,
    required this.fit,
    required this.width,
    required this.height,
    required this.cacheWidth,
    required this.cacheHeight,
    required this.placeholder,
    required this.progressPlaceholder,
    required this.fadeInDuration,
    required this.fadeOutDuration,
    required this.cacheManager,
  });

  final String uri;
  final String? fallbackUri;
  final String contentVersion;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? cacheWidth;
  final int? cacheHeight;
  final Widget? placeholder;
  final Widget? progressPlaceholder;
  final Duration fadeInDuration;
  final Duration fadeOutDuration;
  final BaseCacheManager? cacheManager;

  @override
  State<_GsImage> createState() => _GsImageState();
}

class _GsImageState extends State<_GsImage> {
  String? _url;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant _GsImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uri != widget.uri) {
      _url = null;
      _failed = false;
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final value = await FirestoreImageUriResolver.resolveGsUri(widget.uri);
    if (!mounted) return;
    setState(() {
      _url = value;
      _failed = value == null || value.isEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      final fallback = widget.fallbackUri?.trim() ?? '';
      if (fallback.isNotEmpty && fallback != widget.uri) {
        return FirestoreImage(
          uri: fallback,
          contentVersion: widget.contentVersion,
          fit: widget.fit,
          width: widget.width,
          height: widget.height,
          memCacheWidth: widget.cacheWidth,
          memCacheHeight: widget.cacheHeight,
          placeholder: widget.placeholder,
          progressPlaceholder: widget.progressPlaceholder,
          fadeInDuration: widget.fadeInDuration,
          fadeOutDuration: widget.fadeOutDuration,
          cacheManager: widget.cacheManager,
        );
      }
      return widget.placeholder ??
          _fallback(widget.width, widget.height, widget.fit);
    }
    final url = _url;
    if (url == null) return widget.progressPlaceholder ?? _loading();
    return _NetworkImage(
      url: url,
      sourceUri: widget.uri,
      fallbackUri: widget.fallbackUri,
      contentVersion: widget.contentVersion,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      cacheWidth: widget.cacheWidth,
      cacheHeight: widget.cacheHeight,
      placeholder: widget.placeholder,
      progressPlaceholder: widget.progressPlaceholder,
      fadeInDuration: widget.fadeInDuration,
      fadeOutDuration: widget.fadeOutDuration,
      cacheManager: widget.cacheManager,
    );
  }
}

class _DataUriImage extends StatefulWidget {
  const _DataUriImage({
    required this.uri,
    required this.fit,
    required this.width,
    required this.height,
    required this.cacheWidth,
    required this.cacheHeight,
    required this.placeholder,
  });

  final String uri;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? cacheWidth;
  final int? cacheHeight;
  final Widget? placeholder;

  @override
  State<_DataUriImage> createState() => _DataUriImageState();
}

class _DataUriImageState extends State<_DataUriImage> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _DataUriImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uri != widget.uri) {
      _bytes = null;
      _load();
    }
  }

  Future<void> _load() async {
    final started = Stopwatch()..start();
    final value = await FirestoreDataUriBytesCache.bytesFor(widget.uri);
    GetEstimatesMediaTelemetry.emit(
      MediaLoadMetric(
        stage: MediaLoadStage.decode,
        duration: started.elapsed,
        host: 'embedded',
        redactedKey: redactedMediaKey(stableMediaCacheKey(widget.uri)),
        byteCount: value?.length,
      ),
    );
    if (mounted) setState(() => _bytes = value);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null || bytes.isEmpty) {
      return widget.placeholder ??
          _fallback(widget.width, widget.height, widget.fit);
    }
    return Image.memory(
      bytes,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      cacheWidth: widget.cacheWidth,
      cacheHeight: widget.cacheHeight,
      gaplessPlayback: true,
    );
  }
}

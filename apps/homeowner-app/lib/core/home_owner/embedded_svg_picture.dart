import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'embedded_svg_assets.g.dart';

final Map<String, String> _svgXmlCache = {};
final Map<String, Future<String?>> _svgDecodeInFlight = {};

/// Top-level (required for [compute]).
String _decodeSvgBase64ToUtf8(String b64) {
  return utf8.decode(base64Decode(b64));
}

/// Decodes embedded base64 SVG in a background isolate, then caches UTF-8 XML
/// for [SvgPicture.string]. Reuses in-flight [Future]s for the same [assetPath].
Future<String?> embeddedSvgXmlForAsset(String assetPath) async {
  if (!kEmbeddedSvgBase64.containsKey(assetPath)) return null;
  if (_svgXmlCache.containsKey(assetPath)) {
    return _svgXmlCache[assetPath]!;
  }
  if (_svgDecodeInFlight.containsKey(assetPath)) {
    return _svgDecodeInFlight[assetPath]!;
  }
  final f = () async {
    try {
      final b64 = kEmbeddedSvgBase64[assetPath]!;
      final xml = await compute(_decodeSvgBase64ToUtf8, b64);
      _svgXmlCache[assetPath] = xml;
      return xml;
    } finally {
      _svgDecodeInFlight.remove(assetPath);
    }
  }();
  _svgDecodeInFlight[assetPath] = f;
  return f;
}

/// Same roles as [SvgPicture.asset], but uses in-memory embedded SVG when available
/// (no asset bundle read). Original fills/strokes are preserved when [color] is null
/// and [colorFilter] is null.
class EmbeddedSvgPicture extends StatefulWidget {
  const EmbeddedSvgPicture.asset(
    this.assetName, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.matchTextDirection = false,
    this.allowDrawingOutsideViewBox = false,
    this.placeholderBuilder,
    this.color,
    this.colorBlendMode = BlendMode.srcIn,
    this.semanticsLabel,
    this.excludeFromSemantics = false,
    this.clipBehavior = Clip.hardEdge,
    this.theme,
    this.colorFilter,
  });

  final String assetName;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final bool matchTextDirection;
  final bool allowDrawingOutsideViewBox;
  final WidgetBuilder? placeholderBuilder;
  final Color? color;
  final BlendMode colorBlendMode;
  final String? semanticsLabel;
  final bool excludeFromSemantics;
  final Clip clipBehavior;
  final SvgTheme? theme;
  final ColorFilter? colorFilter;

  @override
  State<EmbeddedSvgPicture> createState() => _EmbeddedSvgPictureState();
}

class _EmbeddedSvgPictureState extends State<EmbeddedSvgPicture> {
  late Future<String?> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _loadXml();
  }

  @override
  void didUpdateWidget(covariant EmbeddedSvgPicture oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetName != widget.assetName) {
      setState(() {
        _loadFuture = _loadXml();
      });
    }
  }

  Future<String?> _loadXml() {
    if (!kEmbeddedSvgBase64.containsKey(widget.assetName)) {
      return Future<String?>.value(null);
    }
    return embeddedSvgXmlForAsset(widget.assetName);
  }

  SvgPicture _stringPicture(String xml) {
    final ColorFilter? resolvedFilter = widget.colorFilter ??
        (widget.color != null
            ? ColorFilter.mode(widget.color!, widget.colorBlendMode)
            : null);
    return SvgPicture.string(
      xml,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      alignment: widget.alignment,
      matchTextDirection: widget.matchTextDirection,
      allowDrawingOutsideViewBox: widget.allowDrawingOutsideViewBox,
      placeholderBuilder: widget.placeholderBuilder,
      semanticsLabel: widget.semanticsLabel,
      excludeFromSemantics: widget.excludeFromSemantics,
      clipBehavior: widget.clipBehavior,
      theme: widget.theme,
      colorFilter: resolvedFilter,
    );
  }

  SvgPicture _assetPicture() {
    final ColorFilter? resolvedFilter = widget.colorFilter ??
        (widget.color != null
            ? ColorFilter.mode(widget.color!, widget.colorBlendMode)
            : null);
    return SvgPicture.asset(
      widget.assetName,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      alignment: widget.alignment,
      matchTextDirection: widget.matchTextDirection,
      allowDrawingOutsideViewBox: widget.allowDrawingOutsideViewBox,
      placeholderBuilder: widget.placeholderBuilder,
      semanticsLabel: widget.semanticsLabel,
      excludeFromSemantics: widget.excludeFromSemantics,
      clipBehavior: widget.clipBehavior,
      theme: widget.theme,
      colorFilter: resolvedFilter,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!kEmbeddedSvgBase64.containsKey(widget.assetName)) {
      return _assetPicture();
    }
    final syncXml = _svgXmlCache[widget.assetName];
    if (syncXml != null && syncXml.isNotEmpty) {
      return _stringPicture(syncXml);
    }
    return FutureBuilder<String?>(
      future: _loadFuture,
      builder: (context, snapshot) {
        final xml = snapshot.data;
        if (xml != null && xml.isNotEmpty) {
          return _stringPicture(xml);
        }
        if (snapshot.connectionState != ConnectionState.done) {
          // Same asset path; brief overlap with [compute] only on first shell frame.
          return _assetPicture();
        }
        return _assetPicture();
      },
    );
  }
}

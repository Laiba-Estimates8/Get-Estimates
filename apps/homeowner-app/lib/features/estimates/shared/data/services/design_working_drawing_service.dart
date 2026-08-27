import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app/features/estimates/shared/data/services/ollama_window_geometry_service.dart';
import 'package:image/image.dart' as img;

/// Converts the selected inspiration image into a dimension-ready technical
/// trace. AI is used only to locate and classify the selected product; the
/// actual drawing pixels are deterministically derived from the source image.
final class DesignWorkingDrawingService {
  DesignWorkingDrawingService._();

  static const _maxAnalysisSide = 768;
  static const _maxDrawingSide = 900;

  /// Chooses the cleanest technical/elevation reference from every image
  /// attached to the selected design. White-background references are
  /// preferred over lifestyle photographs; when several exist, the last one
  /// wins because gallery records conventionally keep the elevation last.
  static Future<DesignWorkingDrawingResult?> createFromCandidates({
    required List<Uint8List> sourceImages,
    required String category,
    required String title,
    DesignImageAnalyzer? analyzer,
  }) async {
    final candidates = sourceImages.where((bytes) => bytes.isNotEmpty).toList();
    if (candidates.isEmpty) return null;

    var selected = candidates.last;
    for (final bytes in candidates) {
      final decoded = img.decodeImage(bytes);
      if (decoded != null && _whiteBackgroundBounds(decoded) != null) {
        selected = bytes;
      }
    }
    return create(
      sourceBytes: selected,
      category: category,
      title: title,
      analyzer: analyzer,
    );
  }

  static Future<DesignWorkingDrawingResult?> create({
    required Uint8List sourceBytes,
    required String category,
    required String title,
    DesignImageAnalyzer? analyzer,
  }) async {
    if (sourceBytes.isEmpty) return null;
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null || decoded.width < 8 || decoded.height < 8) return null;

    final analysisBytes = _analysisImageBytes(decoded);
    final analysis = await (analyzer ?? _ollamaAnalyzer)(
      analysisBytes,
      category,
      title,
    );
    final analyzedBounds = _boundsFromAnalysis(analysis);
    final automaticWhiteBackgroundBounds = _whiteBackgroundBounds(decoded);
    final bounds = automaticWhiteBackgroundBounds ?? analyzedBounds;
    final drawingBytes = _createTechnicalTrace(
      decoded,
      bounds: bounds,
      cleanStudioBackground: automaticWhiteBackgroundBounds != null,
    );
    if (drawingBytes.isEmpty) return null;

    return DesignWorkingDrawingResult(
      drawingBytes: drawingBytes,
      analysis: analysis ?? const <String, dynamic>{},
      analysisSource: automaticWhiteBackgroundBounds != null
          ? 'white_background_trace'
          : analysis?['analysisSource']?.toString() ?? 'source_trace',
    );
  }

  static Future<Map<String, dynamic>?> _ollamaAnalyzer(
    Uint8List imageBytes,
    String category,
    String title,
  ) {
    return OllamaWindowGeometryService.analyze(
      imageBytes,
      category: category,
      title: title,
    );
  }

  static Uint8List _analysisImageBytes(img.Image source) {
    final longest = math.max(source.width, source.height);
    final resized = longest <= _maxAnalysisSide
        ? img.Image.from(source, noAnimation: true)
        : img.copyResize(
            source,
            width: source.width >= source.height ? _maxAnalysisSide : null,
            height: source.height > source.width ? _maxAnalysisSide : null,
            interpolation: img.Interpolation.linear,
          );
    return img.encodeJpg(resized, quality: 82);
  }

  static _NormalizedBounds _boundsFromAnalysis(Map<String, dynamic>? analysis) {
    final raw = analysis?['productBounds'];
    if (raw is! Map) return const _NormalizedBounds.full();
    final map = Map<String, dynamic>.from(raw);
    final left = _normalized(map['left']);
    final top = _normalized(map['top']);
    final right = _normalized(map['right']);
    final bottom = _normalized(map['bottom']);
    if (right - left < 0.18 || bottom - top < 0.18) {
      return const _NormalizedBounds.full();
    }
    const padding = 0.025;
    return _NormalizedBounds(
      left: (left - padding).clamp(0, 1),
      top: (top - padding).clamp(0, 1),
      right: (right + padding).clamp(0, 1),
      bottom: (bottom + padding).clamp(0, 1),
    );
  }

  static double _normalized(Object? value) {
    final parsed = value is num
        ? value.toDouble()
        : double.tryParse('$value') ?? 0;
    return parsed.clamp(0, 1);
  }

  /// Locates a product presented on a clean white studio background without
  /// sending the customer image to an external service. This removes empty
  /// canvas before Sobel tracing, producing a much cleaner elevation.
  static _NormalizedBounds? _whiteBackgroundBounds(img.Image source) {
    final step = math.max(1, math.min(source.width, source.height) ~/ 120);
    var borderSamples = 0;
    var lightBorderSamples = 0;

    bool isLightNeutral(img.Pixel pixel) {
      if (pixel.aNormalized < 0.1) return true;
      final maxChannel = math.max(
        pixel.rNormalized,
        math.max(pixel.gNormalized, pixel.bNormalized),
      );
      final minChannel = math.min(
        pixel.rNormalized,
        math.min(pixel.gNormalized, pixel.bNormalized),
      );
      return pixel.luminanceNormalized >= 0.90 &&
          maxChannel - minChannel <= 0.12;
    }

    void sampleBorder(int x, int y) {
      borderSamples++;
      if (isLightNeutral(source.getPixel(x, y))) lightBorderSamples++;
    }

    for (var x = 0; x < source.width; x += step) {
      sampleBorder(x, 0);
      sampleBorder(x, source.height - 1);
    }
    for (var y = step; y < source.height - 1; y += step) {
      sampleBorder(0, y);
      sampleBorder(source.width - 1, y);
    }
    if (borderSamples == 0 || lightBorderSamples / borderSamples < 0.68) {
      return null;
    }

    var minX = source.width;
    var minY = source.height;
    var maxX = -1;
    var maxY = -1;
    var foregroundCount = 0;
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        if (pixel.aNormalized < 0.1 || pixel.luminanceNormalized >= 0.88) {
          continue;
        }
        foregroundCount++;
        minX = math.min(minX, x);
        minY = math.min(minY, y);
        maxX = math.max(maxX, x);
        maxY = math.max(maxY, y);
      }
    }

    final minimumForeground = (source.width * source.height * 0.004).round();
    if (foregroundCount < minimumForeground || maxX <= minX || maxY <= minY) {
      return null;
    }

    final detectedWidth = maxX - minX + 1;
    final detectedHeight = maxY - minY + 1;
    if (detectedWidth < source.width * 0.12 ||
        detectedHeight < source.height * 0.12) {
      return null;
    }

    final padX = math.max(3, (detectedWidth * 0.035).round());
    final padY = math.max(3, (detectedHeight * 0.05).round());
    return _NormalizedBounds(
      left: ((minX - padX) / source.width).clamp(0, 1),
      top: ((minY - padY) / source.height).clamp(0, 1),
      right: ((maxX + padX + 1) / source.width).clamp(0, 1),
      bottom: ((maxY + padY + 1) / source.height).clamp(0, 1),
    );
  }

  static Uint8List _createTechnicalTrace(
    img.Image source, {
    required _NormalizedBounds bounds,
    required bool cleanStudioBackground,
  }) {
    final x = (bounds.left * source.width).round().clamp(0, source.width - 1);
    final y = (bounds.top * source.height).round().clamp(0, source.height - 1);
    final right = (bounds.right * source.width).round().clamp(
      x + 1,
      source.width,
    );
    final bottom = (bounds.bottom * source.height).round().clamp(
      y + 1,
      source.height,
    );
    var cropped = img.copyCrop(
      source,
      x: x,
      y: y,
      width: right - x,
      height: bottom - y,
    );
    final longest = math.max(cropped.width, cropped.height);
    if (longest > _maxDrawingSide) {
      cropped = img.copyResize(
        cropped,
        width: cropped.width >= cropped.height ? _maxDrawingSide : null,
        height: cropped.height > cropped.width ? _maxDrawingSide : null,
        interpolation: img.Interpolation.linear,
      );
    }

    // A light pre-blur keeps narrow panel separators and inserts intact. Noise
    // is removed later by connected-component filtering, not by erasing the
    // selected design's geometry.
    final colorSurface = img.gaussianBlur(cropped, radius: 1);
    final grayscale = img.grayscale(colorSurface);
    final edges = img.sobel(grayscale, amount: 1.25);
    final output = img.Image(
      width: edges.width,
      height: edges.height,
      numChannels: 4,
    );

    double edgeAt(int x, int y) => edges
        .getPixel(x.clamp(0, edges.width - 1), y.clamp(0, edges.height - 1))
        .luminanceNormalized
        .toDouble();

    // First collect continuous edge components. Long frame and panel lines are
    // retained; short grain, reflection, shadow, and JPEG fragments are
    // discarded instead of being printed as scratchy drafting marks.
    final pixelCount = edges.width * edges.height;
    final candidates = Uint8List(pixelCount);
    final visited = Uint8List(pixelCount);
    final structuralEdges = Uint8List(pixelCount);
    final edgeThreshold = cleanStudioBackground ? 0.075 : 0.16;
    for (var y = 0; y < edges.height; y++) {
      for (var x = 0; x < edges.width; x++) {
        if (edgeAt(x, y) >= edgeThreshold) {
          candidates[(y * edges.width) + x] = 1;
        }
      }
    }

    for (var start = 0; start < pixelCount; start++) {
      if (candidates[start] == 0 || visited[start] != 0) continue;
      final queue = <int>[start];
      final component = <int>[];
      visited[start] = 1;
      var cursor = 0;
      var minX = start % edges.width;
      var maxX = minX;
      var minY = start ~/ edges.width;
      var maxY = minY;
      while (cursor < queue.length) {
        final index = queue[cursor++];
        component.add(index);
        final x = index % edges.width;
        final y = index ~/ edges.width;
        minX = math.min(minX, x);
        maxX = math.max(maxX, x);
        minY = math.min(minY, y);
        maxY = math.max(maxY, y);
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = x + dx;
            final ny = y + dy;
            if (nx < 0 || ny < 0 || nx >= edges.width || ny >= edges.height) {
              continue;
            }
            final neighbor = (ny * edges.width) + nx;
            if (candidates[neighbor] == 0 || visited[neighbor] != 0) continue;
            visited[neighbor] = 1;
            queue.add(neighbor);
          }
        }
      }

      final componentWidth = maxX - minX + 1;
      final componentHeight = maxY - minY + 1;
      final minimumLinePixels = cleanStudioBackground ? 12 : 80;
      final longHorizontal =
          component.length >= minimumLinePixels &&
          componentWidth >= edges.width * (cleanStudioBackground ? 0.05 : 0.16);
      final longVertical =
          component.length >= minimumLinePixels &&
          componentHeight >=
              edges.height * (cleanStudioBackground ? 0.10 : 0.28);
      final solidDetail =
          cleanStudioBackground &&
          component.length >= 28 &&
          componentWidth >= 4 &&
          componentHeight >= 4;
      final majorStructure =
          component.length >= (cleanStudioBackground ? 180 : 650);
      if (longHorizontal || longVertical || majorStructure || solidDetail) {
        for (final index in component) {
          structuralEdges[index] = 1;
        }
      }
    }

    for (var y = 0; y < edges.height; y++) {
      for (var x = 0; x < edges.width; x++) {
        final index = (y * edges.width) + x;
        final magnitude = edgeAt(x, y);
        final structural = structuralEdges[index] != 0;
        final nextToStructure =
            !structural &&
            ((x > 0 && structuralEdges[index - 1] != 0) ||
                (x + 1 < edges.width && structuralEdges[index + 1] != 0) ||
                (y > 0 && structuralEdges[index - edges.width] != 0) ||
                (y + 1 < edges.height &&
                    structuralEdges[index + edges.width] != 0));
        if (structural || nextToStructure) {
          final strength = ((magnitude - edgeThreshold) / 0.32).clamp(0.0, 1.0);
          final ink = structural
              ? (70 - (strength * 42)).round().clamp(24, 70)
              : 185;
          output.setPixelRgba(x, y, ink, ink, ink, 255);
          continue;
        }

        // Keep the sheet white. On a verified studio reference, a very light
        // product fill makes solid leaves/panels readable without turning
        // walls, plants, sky, and shadows into fabrication marks.
        final pixel = colorSurface.getPixel(x, y);
        final luminance = pixel.luminanceNormalized;
        final fill = !cleanStudioBackground || luminance >= 0.92
            ? 255
            : luminance < 0.25
            ? 205
            : luminance < 0.45
            ? 220
            : luminance < 0.68
            ? 236
            : 247;
        output.setPixelRgba(x, y, fill, fill, fill, 255);
      }
    }
    return img.encodePng(output, level: 6);
  }
}

typedef DesignImageAnalyzer =
    Future<Map<String, dynamic>?> Function(
      Uint8List imageBytes,
      String category,
      String title,
    );

final class DesignWorkingDrawingResult {
  const DesignWorkingDrawingResult({
    required this.drawingBytes,
    required this.analysis,
    required this.analysisSource,
  });

  final Uint8List drawingBytes;
  final Map<String, dynamic> analysis;
  final String analysisSource;
}

final class _NormalizedBounds {
  const _NormalizedBounds({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  const _NormalizedBounds.full() : left = 0, top = 0, right = 1, bottom = 1;

  final double left;
  final double top;
  final double right;
  final double bottom;
}

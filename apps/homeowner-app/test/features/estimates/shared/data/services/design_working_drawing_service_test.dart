import 'dart:typed_data';

import 'package:app/features/estimates/shared/data/services/design_working_drawing_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('technical trace preserves visible source geometry', () async {
    final source = _sampleGateImage();
    final result = await DesignWorkingDrawingService.create(
      sourceBytes: img.encodePng(source),
      category: 'Main Gate',
      title: 'Six-panel geometric gate',
      analyzer: _fullFrameAnalyzer,
    );

    expect(result, isNotNull);
    final drawing = img.decodePng(result!.drawingBytes);
    expect(drawing, isNotNull);
    expect(drawing!.width, lessThan(source.width));
    expect(drawing.height, lessThan(source.height));
    expect(drawing.width, greaterThan(140));
    expect(drawing.height, greaterThan(100));

    final darkPixels = drawing.where((pixel) => pixel.luminance < 190).length;
    expect(darkPixels, greaterThan(700));
    expect(result.analysisSource, 'white_background_trace');
  });

  test('model bounds crop away surrounding room content', () async {
    final source = _sampleGateImage();
    final result = await DesignWorkingDrawingService.create(
      sourceBytes: img.encodePng(source),
      category: 'Main Gate',
      title: 'Six-panel geometric gate',
      analyzer: (bytes, category, title) async => {
        'analysisSource': 'test',
        'productBounds': {
          'left': 0.18,
          'top': 0.15,
          'right': 0.82,
          'bottom': 0.85,
        },
      },
    );

    final drawing = img.decodePng(result!.drawingBytes)!;
    expect(drawing.width, lessThan(source.width));
    expect(drawing.height, lessThan(source.height));
    expect(drawing.width, greaterThan(120));
    expect(drawing.height, greaterThan(90));
  });

  test('white-background product is cropped before tracing', () async {
    final source = img.Image(width: 360, height: 240, numChannels: 4);
    img.fill(source, color: img.ColorRgb8(255, 255, 255));
    img.drawRect(
      source,
      x1: 62,
      y1: 82,
      x2: 298,
      y2: 186,
      color: img.ColorRgb8(55, 48, 43),
      thickness: 7,
    );
    for (final x in [100, 140, 180, 220, 260]) {
      img.drawLine(
        source,
        x1: x,
        y1: 87,
        x2: x,
        y2: 181,
        color: img.ColorRgb8(88, 65, 48),
        thickness: 4,
      );
    }

    final result = await DesignWorkingDrawingService.create(
      sourceBytes: img.encodePng(source),
      category: 'Main Gate',
      title: 'White-background gate elevation',
      analyzer: (bytes, category, title) async => null,
    );

    final drawing = img.decodePng(result!.drawingBytes)!;
    expect(result.analysisSource, 'white_background_trace');
    expect(drawing.width, lessThan(280));
    expect(drawing.height, lessThan(150));
    expect(drawing.width / drawing.height, greaterThan(1.8));
  });

  test(
    'candidate selection prefers the clean elevation over a lifestyle image',
    () async {
      final lifestyle = _sampleGateImage();
      img.fillCircle(
        lifestyle,
        x: 22,
        y: 25,
        radius: 18,
        color: img.ColorRgb8(44, 112, 64),
      );
      final elevation = img.Image(width: 420, height: 260, numChannels: 4);
      img.fill(elevation, color: img.ColorRgb8(255, 255, 255));
      img.drawRect(
        elevation,
        x1: 65,
        y1: 75,
        x2: 355,
        y2: 205,
        color: img.ColorRgb8(42, 42, 42),
        thickness: 8,
      );
      for (final x in [110, 155, 200, 245, 290, 335]) {
        img.drawLine(
          elevation,
          x1: x,
          y1: 82,
          x2: x,
          y2: 198,
          color: img.ColorRgb8(70, 70, 70),
          thickness: 5,
        );
      }

      final result = await DesignWorkingDrawingService.createFromCandidates(
        sourceImages: [img.encodePng(lifestyle), img.encodePng(elevation)],
        category: 'Main Gate',
        title: 'Panel gate with clean elevation',
        analyzer: _fullFrameAnalyzer,
      );

    final drawing = img.decodePng(result!.drawingBytes)!;
    expect(result.analysisSource, 'white_background_trace');
    expect(drawing.width / drawing.height, greaterThan(1.8));
    },
  );
}

Future<Map<String, dynamic>?> _fullFrameAnalyzer(
  Uint8List bytes,
  String category,
  String title,
) async {
  return {
    'analysisSource': 'test',
    'productBounds': {'left': 0, 'top': 0, 'right': 1, 'bottom': 1},
  };
}

img.Image _sampleGateImage() {
  final image = img.Image(width: 240, height: 160, numChannels: 4);
  img.fill(image, color: img.ColorRgb8(245, 242, 234));
  final frame = img.ColorRgb8(45, 64, 57);
  final detail = img.ColorRgb8(94, 135, 114);
  img.drawRect(
    image,
    x1: 42,
    y1: 24,
    x2: 198,
    y2: 136,
    color: frame,
    thickness: 5,
  );
  for (final x in [68, 94, 120, 146, 172]) {
    img.drawLine(
      image,
      x1: x,
      y1: 28,
      x2: x,
      y2: 132,
      color: detail,
      thickness: 3,
    );
  }
  for (final y in [58, 92]) {
    img.drawLine(
      image,
      x1: 46,
      y1: y,
      x2: 194,
      y2: y,
      color: detail,
      thickness: 3,
    );
  }
  img.drawLine(
    image,
    x1: 46,
    y1: 28,
    x2: 194,
    y2: 132,
    color: frame,
    thickness: 2,
  );
  img.drawLine(
    image,
    x1: 194,
    y1: 28,
    x2: 46,
    y2: 132,
    color: frame,
    thickness: 2,
  );
  return image;
}

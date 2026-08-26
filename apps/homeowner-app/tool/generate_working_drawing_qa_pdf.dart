import 'dart:io';
import 'dart:typed_data';

import 'package:app/features/estimates/shared/data/services/design_working_drawing_service.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> main(List<String> args) async {
  final suppliedSource = args.isEmpty ? null : File(args.first);
  final suppliedImage = suppliedSource == null
      ? null
      : img.decodeImage(await suppliedSource.readAsBytes());
  if (suppliedSource != null && suppliedImage == null) {
    throw StateError('Unable to decode ${suppliedSource.path}');
  }
  final samples = suppliedImage == null
      ? _samples()
      : <_Sample>[
          _Sample(
            'Main Gate',
            'White-background gallery reference',
            '18.00 ft',
            '14.00 ft',
            suppliedImage,
          ),
        ];
  final output = File(
    suppliedImage == null
        ? 'output/pdf/working_drawing_multi_category_qa.pdf'
        : 'output/pdf/working_drawing_white_background_gate_qa.pdf',
  );
  output.parent.createSync(recursive: true);
  final document = pw.Document();
  for (final sample in samples) {
    final result = await DesignWorkingDrawingService.create(
      sourceBytes: img.encodePng(sample.image),
      category: sample.category,
      title: sample.title,
      analyzer: suppliedImage == null
          ? (bytes, category, title) async => {
              'analysisSource': 'qa',
              'productBounds': {
                'left': 0.12,
                'top': 0.12,
                'right': 0.88,
                'bottom': 0.88,
              },
            }
          : (bytes, category, title) async => null,
    );
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => _page(sample, result!.drawingBytes),
      ),
    );
  }
  await output.writeAsBytes(await document.save(), flush: true);
  stdout.writeln(output.absolute.path);
}

pw.Widget _page(_Sample sample, List<int> drawingBytes) {
  const green = PdfColor.fromInt(0xFF4C8F70);
  const pale = PdfColor.fromInt(0xFFF1F6F3);
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'GET ESTIMATES',
            style: pw.TextStyle(
              color: green,
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Text('WORKING DRAWING QA', style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
      pw.SizedBox(height: 14),
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: pw.BoxDecoration(
          color: pale,
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          '${sample.category} - ${sample.title}',
          style: pw.TextStyle(
            color: green,
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
      pw.SizedBox(height: 22),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 6,
            child: pw.Container(
              height: 290,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFF7FAF8),
                border: pw.Border.all(
                  color: const PdfColor.fromInt(0xFFD6E4DC),
                ),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'DESIGN-DERIVED WORKING DRAWING',
                        style: pw.TextStyle(
                          color: green,
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'VERIFY ON SITE',
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 12),
                  pw.Row(
                    children: [
                      pw.SizedBox(width: 28),
                      pw.Expanded(child: _dimension(sample.width)),
                    ],
                  ),
                  pw.SizedBox(height: 7),
                  pw.Expanded(
                    child: pw.Row(
                      children: [
                        pw.SizedBox(
                          width: 48,
                          child: _verticalDimension(sample.height),
                        ),
                        pw.Expanded(
                          child: pw.Container(
                            decoration: pw.BoxDecoration(
                              color: PdfColors.white,
                              border: pw.Border.all(
                                color: const PdfColor.fromInt(0xFF334E45),
                                width: 2,
                              ),
                            ),
                            child: pw.Image(
                              pw.MemoryImage(Uint8List.fromList(drawingBytes)),
                              fit: pw.BoxFit.fill,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            flex: 3,
            child: pw.Container(
              height: 290,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(
                  color: const PdfColor.fromInt(0xFFD6E4DC),
                ),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Text(
                    'SELECTED BY USER',
                    style: pw.TextStyle(
                      color: green,
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Expanded(
                    child: pw.Image(
                      pw.MemoryImage(img.encodePng(sample.image)),
                      fit: pw.BoxFit.contain,
                    ),
                  ),
                  pw.SizedBox(height: 7),
                  pw.Text(
                    sample.title,
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 18),
      pw.Text(
        'The drawing is traced from the selected design and proportioned to the user dimensions. Final fabrication measurements must be verified on site.',
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
      ),
      pw.Spacer(),
      pw.Center(
        child: pw.Text(
          'This is a system-generated approximate design elevation.',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
    ],
  );
}

pw.Widget _dimension(String text) {
  return pw.Row(
    children: [
      pw.Text('<', style: const pw.TextStyle(fontSize: 8)),
      pw.Expanded(
        child: pw.Container(
          height: 0.8,
          color: const PdfColor.fromInt(0xFF7AA58F),
        ),
      ),
      pw.Text('>', style: const pw.TextStyle(fontSize: 8)),
      pw.SizedBox(width: 4),
      pw.Text(
        text,
        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
      ),
    ],
  );
}

pw.Widget _verticalDimension(String text) {
  return pw.Column(
    mainAxisAlignment: pw.MainAxisAlignment.center,
    children: [
      pw.Text('^', style: const pw.TextStyle(fontSize: 8)),
      pw.Expanded(
        child: pw.Container(
          width: 0.8,
          color: const PdfColor.fromInt(0xFF7AA58F),
        ),
      ),
      pw.Text('v', style: const pw.TextStyle(fontSize: 8)),
      pw.SizedBox(height: 3),
      pw.Text(
        text,
        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
      ),
    ],
  );
}

List<_Sample> _samples() => [
  _Sample(
    'Windows',
    'Colonial double-hung window',
    '4.00 ft',
    '6.00 ft',
    _window(),
  ),
  _Sample(
    'Main Gate',
    'Geometric six-panel main gate',
    '12.00 ft',
    '7.00 ft',
    _gate(),
  ),
  _Sample(
    'Railings & Grills',
    'Linear safety grill',
    '8.00 ft',
    '4.00 ft',
    _grill(),
  ),
  _Sample(
    'Ceilings',
    'Layered geometric ceiling',
    '14.00 ft',
    '12.00 ft',
    _ceiling(),
  ),
];

img.Image _canvas() {
  final image = img.Image(width: 420, height: 300, numChannels: 4);
  img.fill(image, color: img.ColorRgb8(245, 241, 232));
  return image;
}

img.Image _window() {
  final image = _canvas();
  final dark = img.ColorRgb8(45, 64, 57);
  img.drawRect(
    image,
    x1: 70,
    y1: 40,
    x2: 350,
    y2: 260,
    color: dark,
    thickness: 8,
  );
  img.drawLine(
    image,
    x1: 210,
    y1: 45,
    x2: 210,
    y2: 255,
    color: dark,
    thickness: 5,
  );
  for (final y in [95, 150, 205]) {
    img.drawLine(
      image,
      x1: 75,
      y1: y,
      x2: 345,
      y2: y,
      color: dark,
      thickness: 4,
    );
  }
  return image;
}

img.Image _gate() {
  final image = _canvas();
  final dark = img.ColorRgb8(45, 64, 57);
  img.drawRect(
    image,
    x1: 55,
    y1: 55,
    x2: 365,
    y2: 245,
    color: dark,
    thickness: 8,
  );
  for (final x in [105, 155, 210, 265, 315]) {
    img.drawLine(
      image,
      x1: x,
      y1: 60,
      x2: x,
      y2: 240,
      color: dark,
      thickness: 4,
    );
  }
  img.drawLine(
    image,
    x1: 60,
    y1: 60,
    x2: 360,
    y2: 240,
    color: dark,
    thickness: 4,
  );
  img.drawLine(
    image,
    x1: 360,
    y1: 60,
    x2: 60,
    y2: 240,
    color: dark,
    thickness: 4,
  );
  return image;
}

img.Image _grill() {
  final image = _canvas();
  final dark = img.ColorRgb8(45, 64, 57);
  img.drawRect(
    image,
    x1: 45,
    y1: 70,
    x2: 375,
    y2: 230,
    color: dark,
    thickness: 7,
  );
  for (var x = 75; x <= 345; x += 30) {
    img.drawLine(
      image,
      x1: x,
      y1: 75,
      x2: x,
      y2: 225,
      color: dark,
      thickness: 3,
    );
  }
  for (final y in [115, 150, 185]) {
    img.drawLine(
      image,
      x1: 50,
      y1: y,
      x2: 370,
      y2: y,
      color: dark,
      thickness: 3,
    );
  }
  return image;
}

img.Image _ceiling() {
  final image = _canvas();
  final dark = img.ColorRgb8(45, 64, 57);
  for (var inset = 45; inset <= 105; inset += 20) {
    img.drawRect(
      image,
      x1: inset,
      y1: inset ~/ 2,
      x2: 420 - inset,
      y2: 300 - (inset ~/ 2),
      color: dark,
      thickness: 4,
    );
  }
  img.drawLine(
    image,
    x1: 105,
    y1: 52,
    x2: 315,
    y2: 248,
    color: dark,
    thickness: 3,
  );
  img.drawLine(
    image,
    x1: 315,
    y1: 52,
    x2: 105,
    y2: 248,
    color: dark,
    thickness: 3,
  );
  return image;
}

final class _Sample {
  const _Sample(this.category, this.title, this.width, this.height, this.image);
  final String category;
  final String title;
  final String width;
  final String height;
  final img.Image image;
}

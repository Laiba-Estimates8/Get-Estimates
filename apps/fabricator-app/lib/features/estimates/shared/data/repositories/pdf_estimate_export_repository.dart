import 'dart:typed_data';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../domain/repositories/estimate_export_repository.dart';

class PdfEstimateExportRepository implements EstimateExportRepository {
  const PdfEstimateExportRepository();

  static Future<Uint8List> buildPdf({
    required String title,
    required Map<String, String> rows,
  }) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 20),
          for (final row in rows.entries)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Text('${row.key}: ${row.value}'),
            ),
        ],
      ),
    );
    return document.save();
  }

  @override
  Future<void> share({
    required String title,
    required Map<String, String> rows,
  }) async {
    await Printing.sharePdf(
      bytes: await buildPdf(title: title, rows: rows),
      filename:
          '${title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}_estimate.pdf',
    );
  }
}

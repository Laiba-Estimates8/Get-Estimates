import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/core/auth/synthetic_auth_email.dart';
import 'package:app/core/images/firestore_data_uri_bytes_cache.dart';
import 'package:app/core/images/firestore_image_uri_resolver.dart';
import 'package:app/data/services/material_pricing_service.dart';
import 'package:app/data/services/window_estimate_material_pricing.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds homeowner estimate PDFs with a shared template (header, pricing box,
/// specs table, image grid, details, footer). Window estimates use one page
/// per window plus an optional combined summary page.
final class HomeOwnerEstimatePdfBuilder {
  HomeOwnerEstimatePdfBuilder._();

  static const _logoAsset = 'assets/images/home_owner_logo.png';
  static const _watermarkAsset = 'assets/images/home_owner_pdf_watermark.png';
  /// 90% transparent watermark (10% visible).
  static const double _watermarkOpacity = 0.1;
  static const _borderColor = PdfColor.fromInt(0xFF4C8F70);
  static const _footerAddress = 'Plot#124, Block L, Johar Town, Lahore';
  static const _maxGridImages = 6;
  static const _maxGridImagesSinglePage = 4;
  static const _pdfImageMaxSide = 520;
  static const _pdfResizeMinBytes = 96 * 1024;
  static const _gridColumns = 3;
  static const _gridRows = 2;
  static const _pageMargin = 36.0;
  static const _imageRowGap = 8.0;
  static const _cornerRadius = 8.0;
  static final _pkrFormat = NumberFormat('#,##0.00', 'en_PK');

  static Future<Uint8List> build({
    required String estimateTitle,
    required String materialType,
    required List<String> windowNames,
    required List<Map<String, dynamic>> windowEstimates,
    String? fallbackPreviewAsset,
    List<String>? routePreviewImageAssets,
    List<List<String>>? perWindowImageUriHints,
  }) async {
    final loaded = await Future.wait<Object?>([
      _loadUserHeader(),
      _loadAssetBytes(_logoAsset),
      _loadAssetBytes(_watermarkAsset),
    ]);
    final header = loaded[0] as ({String fullName, String contact});
    final logoBytes = loaded[1] as Uint8List?;
    final watermarkBytes = loaded[2] as Uint8List?;
    final dateLabel = DateFormat('dd MMM yyyy').format(DateTime.now());
    final flowTitle = _flowEstimateTitle(materialType);
    final selectionLabel = _selectedCompanyOrOriginLabel(
      materialType,
      windowEstimates,
    );
    final pricingDoc = await _loadMaterialPricingDoc();
    final brandKey = WindowEstimateMaterialPricing.selectedBrandKeyForWindows(
      materialType,
      windowEstimates,
    );
    final projectTotalPkr = brandKey != null && windowEstimates.isNotEmpty
        ? WindowEstimateMaterialPricing.totalPkrAcrossWindowsForBrandKey(
            doc: pricingDoc,
            materialType: materialType,
            windowEstimates: windowEstimates,
            brandKey: brandKey,
          )
        : null;

    final doc = pw.Document();
    final count = windowNames.isEmpty ? 1 : windowNames.length;
    final windowLines = <_WindowEstimateLine>[];

    for (var i = 0; i < count; i++) {
      final est = i < windowEstimates.length
          ? windowEstimates[i]
          : <String, dynamic>{};
      final windowTitle = _windowTitle(windowNames, i);
      final hints = perWindowImageUriHints != null && i < perWindowImageUriHints.length
          ? perWindowImageUriHints[i]
          : const <String>[];
      final product = await _loadProductContext(
        est,
        imageUriHints: hints,
        routePreviewImageAssets: routePreviewImageAssets,
        fallbackPreviewAsset: fallbackPreviewAsset,
      );
      final imageBytes = await _loadGridImageBytes(
        product.imageUris,
        maxCount: _maxGridImages,
      );
      final specRows = _specRowsForWindow(
        est: est,
        materialType: materialType,
      );
      final windowAmountPkr = brandKey != null
          ? WindowEstimateMaterialPricing.totalPkrForBrand(
              doc: pricingDoc,
              materialType: materialType,
              estimate: est,
              brandKey: brandKey,
              areaSqFt: WindowEstimateMaterialPricing.areaSqFt(est),
              hasMesh: WindowEstimateMaterialPricing.hasMesh(est),
            )
          : null;

      windowLines.add(
        _WindowEstimateLine(
          title: windowTitle,
          dimensions: WindowEstimateMaterialPricing.dimensionsAreaSqFtLabel(est),
          amountPkr: windowAmountPkr,
        ),
      );

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          build: (context) {
            return _pageWithWatermark(
              watermarkBytes: watermarkBytes,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(
                    logoBytes: logoBytes,
                    dateLabel: dateLabel,
                    fullName: header.fullName,
                    contact: header.contact,
                  ),
                  pw.SizedBox(height: 14),
                  pw.Text(
                    flowTitle,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: _borderColor,
                    ),
                  ),
                  if (estimateTitle.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      estimateTitle.trim(),
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 10),
                  _buildPricingBox(
                    selectionFieldLabel:
                        materialType.trim().toLowerCase() == 'upvc'
                            ? 'Material Origin'
                            : 'Company',
                    selectionLabel: selectionLabel,
                    amountPkr: windowAmountPkr,
                    amountCaption: count > 1
                        ? 'Estimated Amount (this window)'
                        : 'Estimated Amount',
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    windowTitle,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  _buildSpecsTable(specRows),
                  pw.SizedBox(height: 10),
                  _buildImageGrid(imageBytes),
                  pw.SizedBox(height: 14),
                  _buildDetailsSection(
                    title: product.title,
                    description: product.description,
                  ),
                  pw.Spacer(),
                  _buildFooter(),
                ],
              ),
            );
          },
        ),
      );
    }

    if (count > 1) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          build: (context) {
            return _pageWithWatermark(
              watermarkBytes: watermarkBytes,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(
                    logoBytes: logoBytes,
                    dateLabel: dateLabel,
                    fullName: header.fullName,
                    contact: header.contact,
                  ),
                  pw.SizedBox(height: 14),
                  pw.Text(
                    flowTitle,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: _borderColor,
                    ),
                  ),
                  if (estimateTitle.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      estimateTitle.trim(),
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 12),
                  pw.Text(
                    'Estimate Summary',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Combined estimate for all $count windows',
                    style: const pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  _buildProjectSummaryTable(
                    materialType: materialType,
                    selectionLabel: selectionLabel,
                    windowLines: windowLines,
                    projectTotalPkr: projectTotalPkr,
                  ),
                  pw.Spacer(),
                  _buildFooter(),
                ],
              ),
            );
          },
        ),
      );
    }

    return doc.save();
  }

  /// Single-page estimate PDF (ceilings, grills, main gate, aluminum panels, …).
  static Future<Uint8List> buildSingle({
    required String flowTitle,
    required String estimateTitle,
    required List<({String label, String value})> specRows,
    required double? estimatedAmountPkr,
    String selectionFieldLabel = 'Type',
    String selectionLabel = '—',
    String sectionTitle = 'Summary',
    String? productId,
    String? inspirationDesignId,
    String? productDescription,
    String? productTitle,
    String? previewImageUrl,
    String? fallbackPreviewAsset,
    List<String>? previewImageAssets,
  }) async {
    final dateLabel = DateFormat('dd MMM yyyy').format(DateTime.now());

    final est = <String, dynamic>{
      if (productId != null && productId.trim().isNotEmpty)
        'inspiration_product_id': productId.trim(),
      if (inspirationDesignId != null && inspirationDesignId.trim().isNotEmpty)
        'inspiration_design_id': inspirationDesignId.trim(),
      if (previewImageUrl != null && previewImageUrl.trim().isNotEmpty)
        'preview_image_url': previewImageUrl.trim(),
    };

    final results = await Future.wait<Object?>([
      _loadUserHeader(),
      _loadAssetBytes(_logoAsset),
      _loadAssetBytes(_watermarkAsset),
      _loadProductContext(
        est,
        descriptionOverride: productDescription,
        productTitleOverride: productTitle ?? estimateTitle,
        routePreviewImageAssets: previewImageAssets,
        fallbackPreviewAsset: fallbackPreviewAsset,
      ),
    ]);
    final header = results[0] as ({String fullName, String contact});
    final logoBytes = results[1] as Uint8List?;
    final watermarkBytes = results[2] as Uint8List?;
    final product = results[3]
        as ({String title, String description, List<String> imageUris});

    final imageBytes = await _loadGridImageBytes(
      product.imageUris,
      maxCount: _maxGridImagesSinglePage,
    );

    final productTitleForPricing = product.title.trim().isNotEmpty
        ? product.title.trim()
        : estimateTitle.trim().isNotEmpty
            ? estimateTitle.trim()
            : selectionLabel.trim().isNotEmpty
                ? selectionLabel.trim()
                : '—';

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) {
          return _pageWithWatermark(
            watermarkBytes: watermarkBytes,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildHeader(
                  logoBytes: logoBytes,
                  dateLabel: dateLabel,
                  fullName: header.fullName,
                  contact: header.contact,
                ),
                pw.SizedBox(height: 14),
                pw.Text(
                  flowTitle,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: _borderColor,
                  ),
                ),
                if (estimateTitle.trim().isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    estimateTitle.trim(),
                    style: const pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
                pw.SizedBox(height: 10),
                _buildPricingBox(
                  selectionFieldLabel: 'Title of product',
                  selectionLabel: productTitleForPricing,
                  amountPkr: estimatedAmountPkr,
                  amountCaption: 'Estimated Amount',
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  sectionTitle,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                _buildSpecsTable(specRows),
                pw.SizedBox(height: 10),
                _buildImageGrid(imageBytes),
                pw.SizedBox(height: 14),
                _buildDetailsSection(
                  title: product.title,
                  description: product.description,
                ),
                pw.Spacer(),
                _buildFooter(),
              ],
            ),
          );
        },
      ),
    );

    return doc.save();
  }

  static String _flowEstimateTitle(String materialType) {
    return switch (materialType.trim().toLowerCase()) {
      'aluminum' => 'Aluminum Window Estimate',
      'upvc' => 'uPVC Windows Estimate',
      _ => 'Windows Estimate',
    };
  }

  static String _selectedCompanyOrOriginLabel(
    String materialType,
    List<Map<String, dynamic>> windowEstimates,
  ) {
    final isUpvc = materialType.trim().toLowerCase() == 'upvc';
    if (isUpvc) {
      return WindowEstimateMaterialPricing.firstNonEmptyMaterialOrigin(
            windowEstimates,
          ) ??
          '—';
    }
    for (final row in windowEstimates) {
      final company = (row['company'] ?? '').toString().trim();
      if (company.isNotEmpty) return company;
    }
    return '—';
  }

  static Future<MaterialPricingDoc> _loadMaterialPricingDoc() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('material_pricing')
          .get();
      return MaterialPricingDoc.fromFirestore(snap.data());
    } catch (_) {
      return MaterialPricingDoc.defaults();
    }
  }

  static String _formatPkr(double? amount) {
    if (amount == null || amount <= 0) return '—';
    return 'PKR ${_pkrFormat.format(amount)}';
  }

  static pw.Widget _buildPricingBox({
    required String selectionFieldLabel,
    required String selectionLabel,
    required double? amountPkr,
    required String amountCaption,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderColor, width: 1.2),
        borderRadius: pw.BorderRadius.circular(8),
        color: const PdfColor.fromInt(0xFFF0F5F3),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 2,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  selectionFieldLabel,
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  selectionLabel,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'APPROX',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: _borderColor,
                  ),
                ),
                pw.Text(
                  amountCaption,
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  _formatPkr(amountPkr),
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: _borderColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildProjectSummaryTable({
    required String materialType,
    required String selectionLabel,
    required List<_WindowEstimateLine> windowLines,
    required double? projectTotalPkr,
  }) {
    final isUpvc = materialType.trim().toLowerCase() == 'upvc';
    final fieldLabel = isUpvc ? 'Material Origin' : 'Company';

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _borderColor, width: 1.2),
            borderRadius: pw.BorderRadius.circular(8),
            color: const PdfColor.fromInt(0xFFF0F5F3),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      fieldLabel,
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      selectionLabel,
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _borderColor, width: 1.2),
          ),
          child: pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
            columnWidths: {
              0: const pw.FlexColumnWidth(2.4),
              1: const pw.FlexColumnWidth(1.6),
              2: const pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  _tableCell('Window', bold: true),
                  _tableCell('Dimensions', bold: true),
                  _tableCell('Estimated Amount', bold: true),
                ],
              ),
              for (final line in windowLines)
                pw.TableRow(
                  children: [
                    _tableCell(line.title),
                    _tableCell(line.dimensions),
                    _tableCell(_formatPkr(line.amountPkr)),
                  ],
                ),
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                children: [
                  _tableCell('Total', bold: true),
                  _tableCell(''),
                  _tableCell(
                    _formatPkr(projectTotalPkr),
                    bold: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _pageWithWatermark({
    required Uint8List? watermarkBytes,
    required pw.Widget child,
  }) {
    if (watermarkBytes == null || watermarkBytes.isEmpty) {
      return child;
    }

    final contentWidth = PdfPageFormat.a4.width - (_pageMargin * 2);
    final watermarkSize = contentWidth * 0.72;

    return pw.Stack(
      children: [
        pw.Positioned.fill(
          child: pw.Align(
            alignment: pw.Alignment.center,
            child: pw.Opacity(
              opacity: _watermarkOpacity,
              child: pw.Image(
                pw.MemoryImage(watermarkBytes),
                width: watermarkSize,
                height: watermarkSize,
                fit: pw.BoxFit.contain,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }

  static pw.Widget _buildHeader({
    required Uint8List? logoBytes,
    required String dateLabel,
    required String fullName,
    required String contact,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (logoBytes != null)
          pw.Image(
            pw.MemoryImage(logoBytes),
            width: 120,
            height: 40,
            fit: pw.BoxFit.contain,
          )
        else
          pw.Text(
            'Get Estimates',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: _borderColor,
            ),
          ),
        pw.Spacer(),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            _headerMetaLine('Date', dateLabel),
            pw.SizedBox(height: 4),
            _headerMetaLine('Full Name', fullName),
            pw.SizedBox(height: 4),
            _headerMetaLine('Contact', contact),
          ],
        ),
      ],
    );
  }

  static pw.Widget _headerMetaLine(String label, String value) {
    return pw.RichText(
      text: pw.TextSpan(
        children: [
          pw.TextSpan(
            text: '$label: ',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.TextSpan(
            text: value,
            style: const pw.TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }

  static const _specTableColumns = 3;

  static pw.Widget _buildSpecsTable(List<({String label, String value})> rows) {
    final tableRows = <pw.TableRow>[];
    for (var i = 0; i < rows.length; i += _specTableColumns) {
      final cells = <pw.Widget>[];
      for (var c = 0; c < _specTableColumns; c++) {
        final index = i + c;
        if (index < rows.length) {
          final row = rows[index];
          cells.add(_compactSpecCell(row.label, row.value));
        } else {
          cells.add(
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: pw.SizedBox(),
            ),
          );
        }
      }
      tableRows.add(pw.TableRow(children: cells));
    }

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderColor, width: 1),
        borderRadius: pw.BorderRadius.circular(_cornerRadius),
      ),
      child: pw.ClipRRect(
        horizontalRadius: _cornerRadius,
        verticalRadius: _cornerRadius,
        child: pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          columnWidths: {
            0: const pw.FlexColumnWidth(1),
            1: const pw.FlexColumnWidth(1),
            2: const pw.FlexColumnWidth(1),
          },
          children: tableRows,
        ),
      ),
    );
  }

  static pw.Widget _compactSpecCell(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 7.5,
              color: PdfColors.grey700,
            ),
          ),
          pw.SizedBox(height: 1),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _tableCell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _buildDetailsSection({
    required String title,
    required String description,
  }) {
    final body = description.trim().isNotEmpty ? description.trim() : 'No details';

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text(
          'Details',
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: _borderColor,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _borderColor, width: 1.2),
            borderRadius: pw.BorderRadius.circular(_cornerRadius),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (title.trim().isNotEmpty) ...[
                pw.Text(
                  title.trim(),
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
              ],
              pw.Text(
                body,
                style: const pw.TextStyle(fontSize: 11, lineSpacing: 1.35),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildFooter() {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 12),
      child: pw.Text(
        _footerAddress,
        textAlign: pw.TextAlign.center,
        style: const pw.TextStyle(
          fontSize: 9,
          color: PdfColors.grey700,
        ),
      ),
    );
  }

  static pw.Widget _buildImageGrid(List<Uint8List> imageBytes) {
    if (imageBytes.isEmpty) return pw.SizedBox.shrink();

    final contentWidth =
        PdfPageFormat.a4.width - (_pageMargin * 2);
    final cellSize =
        (contentWidth - (_imageRowGap * (_gridColumns - 1))) / _gridColumns;

    pw.Widget imageCell(Uint8List bytes) {
      return pw.ClipRRect(
        horizontalRadius: _cornerRadius,
        verticalRadius: _cornerRadius,
        child: pw.Image(
          pw.MemoryImage(bytes),
          fit: pw.BoxFit.cover,
          width: cellSize,
          height: cellSize,
        ),
      );
    }

    final rows = <pw.Widget>[];
    for (var r = 0; r < _gridRows; r++) {
      final start = r * _gridColumns;
      if (start >= imageBytes.length) break;

      final end = start + _gridColumns;
      final rowImages = imageBytes.sublist(
        start,
        end > imageBytes.length ? imageBytes.length : end,
      );

      rows.add(
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < rowImages.length; i++) ...[
              if (i > 0) pw.SizedBox(width: _imageRowGap),
              imageCell(rowImages[i]),
            ],
          ],
        ),
      );

      if (r < _gridRows - 1 && end < imageBytes.length) {
        rows.add(pw.SizedBox(height: _imageRowGap));
      }
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: rows,
    );
  }

  static List<({String label, String value})> _specRowsForWindow({
    required Map<String, dynamic> est,
    required String materialType,
  }) {
    final frameW = (est['frame_width'] ?? '—').toString().trim();
    final glassTypeRaw = (est['glass_type'] ?? '—').toString().trim();

    return [
      (
        label: 'Dimensions (sq ft)',
        value: WindowEstimateMaterialPricing.dimensionsAreaSqFtLabel(est),
      ),
      (label: 'Material', value: materialType),
      (
        label: 'Gauge',
        value: WindowEstimateMaterialPricing.gaugeOrPlaceholder(
          est,
          materialType,
        ),
      ),
      (
        label: 'Frame Color',
        value: WindowEstimateMaterialPricing.frameColorLabel(
          est,
          materialType,
        ),
      ),
      (
        label: 'Glazing Type',
        value: WindowEstimateMaterialPricing.glazingLabel(est),
      ),
      (
        label: 'Glass Color',
        value: WindowEstimateMaterialPricing.glassColorLabel(est),
      ),
      (
        label: 'Frame Width',
        value: frameW.isEmpty ? '—' : frameW,
      ),
      (
        label: 'Window Type',
        value: _openingTypeLabel(est),
      ),
      (
        label: 'Glass Type',
        value: glassTypeRaw.isEmpty ? '—' : _glassTypeSummaryDisplay(glassTypeRaw),
      ),
      (
        label: 'Glass Thickness',
        value: (est['glass_thickness'] ?? '—').toString().trim().isEmpty
            ? '—'
            : (est['glass_thickness'] ?? '—').toString().trim(),
      ),
      (
        label: 'Mesh',
        value: WindowEstimateMaterialPricing.hasMesh(est) ? 'Yes' : 'No',
      ),
      (
        label: 'Panels',
        value: '${WindowEstimateMaterialPricing.panelCount(est)}',
      ),
      (
        label: 'Georgian Bar',
        value: WindowEstimateMaterialPricing.georgianBarLabel(est),
      ),
    ];
  }

  static String _windowTitle(List<String> names, int index) {
    if (index < names.length) {
      final raw = names[index].trim();
      if (raw.isNotEmpty) return raw;
    }
    return 'Window ${index + 1}';
  }

  static String _openingTypeLabel(Map<String, dynamic> w) {
    return switch (WindowEstimateMaterialPricing.openingKind(w)) {
      'hinged' => 'Hinged',
      'fixed' => 'Fixed',
      _ => 'Sliding',
    };
  }

  static String _glassTypeSummaryDisplay(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '—';
    final lower = t.toLowerCase();
    if (lower.contains('non') && lower.contains('tamper')) {
      return 'Non-tempered';
    }
    if (lower.contains('tamper') || lower == 'tempered') return 'Tempered';
    return t;
  }

  static Future<({String fullName, String contact})> _loadUserHeader() async {
    final user = FirebaseAuth.instance.currentUser;
    var fullName = user?.displayName?.trim() ?? '';
    var contact = user?.phoneNumber?.trim() ?? '';

    if (user != null) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final data = snap.data();
        if (data != null) {
          if (fullName.isEmpty) {
            fullName = (data['name'] ?? data['displayName'] ?? '')
                .toString()
                .trim();
          }
          final phoneRaw = (data['phoneNumber'] ?? data['phone'] ?? contact)
              .toString()
              .trim();
          if (phoneRaw.isNotEmpty) contact = phoneRaw;
        }
      } catch (_) {
        // PDF export should still work offline with auth-only fields.
      }
      if (contact.isEmpty) {
        final ten = await resolveTenDigitPhoneForUser(user);
        if (ten != null) contact = '+92 $ten';
      }
    }

    return (
      fullName: fullName.isEmpty ? '—' : fullName,
      contact: contact.isEmpty ? '—' : contact,
    );
  }

  static Future<
      ({
        String title,
        String description,
        List<String> imageUris,
      })> _loadProductContext(
    Map<String, dynamic> est, {
    List<String> imageUriHints = const [],
    List<String>? routePreviewImageAssets,
    String? fallbackPreviewAsset,
    String? descriptionOverride,
    String? productTitleOverride,
  }) async {
    var title = (productTitleOverride ?? '').trim();
    var description = (descriptionOverride ?? '').trim();
    final uris = <String>[];

    void addUri(String raw) {
      final t = raw.trim();
      if (t.isEmpty) return;
      if (!uris.contains(t)) uris.add(t);
    }

    for (final hint in imageUriHints) {
      addUri(hint);
    }
    if (routePreviewImageAssets != null) {
      for (final u in routePreviewImageAssets) {
        addUri(u);
      }
    }
    addUri((est['preview_image_url'] ?? '').toString());
    if (uris.isEmpty) {
      final fallback = (fallbackPreviewAsset ?? '').trim();
      if (fallback.isNotEmpty) addUri(fallback);
    }

    // Screen already loaded images/title — skip slow Firestore round-trips.
    if (uris.isNotEmpty && title.isNotEmpty) {
      return (title: title, description: description, imageUris: uris);
    }

    final designId = (est['inspiration_design_id'] ?? '').toString().trim();
    Map<String, dynamic>? designData;
    if (designId.isNotEmpty) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('inspiration_gallery')
            .doc(designId)
            .get();
        if (snap.exists) {
          designData = snap.data() ?? {};
          if (title.isEmpty) {
            title = (designData['title'] ?? '').toString().trim();
          }
          if (description.isEmpty) {
            description = _descriptionFromFirestoreDoc(designData);
          }
          for (final u in _galleryUrisFromFirestoreDoc(designData)) {
            addUri(u);
          }
        }
      } catch (_) {
        // Continue with row-level preview URLs.
      }
    }

    var productId = (est['inspiration_product_id'] ?? '').toString().trim();
    if (productId.isEmpty && designData != null) {
      productId = (designData['productId'] ?? '').toString().trim();
    }
    if (productId.isNotEmpty) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('products')
            .doc(productId)
            .get();
        if (snap.exists) {
          final data = snap.data() ?? {};
          if (title.isEmpty) {
            title = (data['title'] ?? '').toString().trim();
          }
          if (description.isEmpty) {
            description = _descriptionFromFirestoreDoc(data);
          }
          for (final u in _galleryUrisFromFirestoreDoc(data)) {
            addUri(u);
          }
        }
      } catch (_) {
        // Fall back to row preview only.
      }
    }

    if (uris.isEmpty && routePreviewImageAssets != null) {
      for (final u in routePreviewImageAssets) {
        addUri(u);
      }
    }
    if (uris.isEmpty) {
      final fallback = (fallbackPreviewAsset ?? '').trim();
      if (fallback.isNotEmpty) addUri(fallback);
    }

    return (title: title, description: description, imageUris: uris);
  }

  static String _descriptionFromFirestoreDoc(Map<String, dynamic> data) {
    final plain = (data['descriptionText'] ?? data['description'] ?? '')
        .toString()
        .trim();
    if (plain.isNotEmpty) return plain;

    final html = (data['descriptionHtml'] ?? '').toString().trim();
    if (html.isEmpty) return '';
    return html
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static List<String> _galleryUrisFromFirestoreDoc(Map<String, dynamic> data) {
    final out = <String>[];
    void addDistinct(String raw) {
      final t = raw.trim();
      if (t.isEmpty || out.contains(t)) return;
      out.add(t);
    }

    final urls = data['imageUrls'];
    if (urls is List) {
      for (final e in urls) {
        addDistinct(e.toString());
      }
    }
    final codes = data['imageCodes'];
    if (codes is List) {
      for (final e in codes) {
        addDistinct(e.toString());
      }
    }
    final images = data['images'];
    if (images is List) {
      for (final item in images) {
        if (item is Map) {
          final m = Map<String, dynamic>.from(item);
          addDistinct((m['imageCode'] ?? m['url'] ?? '').toString());
        }
      }
    }
    if (out.isEmpty) {
      final primary = resolveFirestoreImageUri(data)?.trim();
      if (primary != null && primary.isNotEmpty) out.add(primary);
    } else {
      final primary = resolveFirestoreImageUri(data)?.trim();
      if (primary != null && primary.isNotEmpty && !out.contains(primary)) {
        out.insert(0, primary);
      }
    }
    return out;
  }

  static Future<List<Uint8List>> _loadGridImageBytes(
    List<String> uris, {
    required int maxCount,
  }) async {
    final slice = uris.take(maxCount).toList();
    if (slice.isEmpty) return const [];

    final loaded = await Future.wait(slice.map(_loadImageBytes));
    final resized = await Future.wait(
      loaded.map((bytes) async {
        if (bytes == null || bytes.isEmpty) return null;
        return _resizeImageBytesForPdf(bytes);
      }),
    );

    return [
      for (final b in resized)
        if (b != null && b.isNotEmpty) b,
    ];
  }

  static Future<Uint8List?> _resizeImageBytesForPdf(Uint8List bytes) async {
    if (bytes.length < _pdfResizeMinBytes) return bytes;
    try {
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: _pdfImageMaxSide,
      );
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) return bytes;
      return byteData.buffer.asUint8List();
    } catch (_) {
      return bytes;
    }
  }

  static Future<Uint8List?> _loadImageBytes(String uri) async {
    final t = uri.trim();
    if (t.isEmpty) return null;
    if (isFirestoreDataImageUri(t)) {
      return FirestoreDataUriBytesCache.bytesFor(t);
    }
    if (t.startsWith('assets/')) {
      return _loadAssetBytes(t);
    }

    var downloadUrl = t;
    if (t.startsWith('gs://')) {
      downloadUrl = await FirestoreImageUriResolver.resolveGsUri(t) ?? '';
      if (downloadUrl.isEmpty) return null;
    }

    if (downloadUrl.startsWith('http://') ||
        downloadUrl.startsWith('https://')) {
      try {
        final file = await DefaultCacheManager().getSingleFile(downloadUrl);
        final bytes = await file.readAsBytes();
        if (bytes.isNotEmpty) return bytes;
      } catch (_) {
        // Fall through to direct HTTP fetch.
      }
      try {
        final response = await http
            .get(Uri.parse(downloadUrl))
            .timeout(
              const Duration(seconds: 20),
              onTimeout: () =>
                  throw TimeoutException('Image download timed out after 20 seconds'),
            );
        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          return response.bodyBytes;
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static Future<Uint8List?> _loadAssetBytes(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

}

final class _WindowEstimateLine {
  const _WindowEstimateLine({
    required this.title,
    required this.dimensions,
    required this.amountPkr,
  });

  final String title;
  final String dimensions;
  final double? amountPkr;
}

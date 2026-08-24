import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/features/auth/data/support/synthetic_auth_email.dart';
import 'package:app/core/images/firestore_data_uri_bytes_cache.dart';
import 'package:app/core/images/firestore_image_uri_resolver.dart';
import 'package:app/core/config/company_payment_details.dart';
import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/features/estimates/shared/data/services/window_estimate_material_pricing.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds homeowner estimate PDFs with a shared template (header, pricing box,
/// specs table, image grid, details, footer). Windows start with a combined
/// brand budget page followed by one selected-design detail page per window.
final class HomeOwnerEstimatePdfBuilder {
  HomeOwnerEstimatePdfBuilder._();

  static const _logoAsset = 'assets/images/home_owner_logo.png';
  static const _watermarkAsset = 'assets/images/home_owner_pdf_watermark.png';

  /// Soft watermark that stays behind the content without reducing contrast.
  static const double _watermarkOpacity = 0.055;
  static const _borderColor = PdfColor.fromInt(0xFF4C8F70);
  static const _footerAddress = 'Plot#124, Block L, Johar Town, Lahore';
  // Four references keep the primary estimate page balanced; additional
  // gallery views continue on dedicated pages below it.
  static const _maxGridImages = 8;
  static const _maxGridImagesSinglePage = 8;
  static const _pdfImageMaxSide = 520;
  static const _pdfResizeMinBytes = 96 * 1024;
  static const _gridColumns = 2;
  static const _gridRows = 4;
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
    final brandBudgetTotals =
        WindowEstimateMaterialPricing.allBrandTotalsAcrossWindows(
          doc: pricingDoc,
          materialType: materialType,
          windowEstimates: windowEstimates,
        );
    final brandBudgetRows = <({String label, double total, double discount})>[
      for (final row in brandBudgetTotals)
        (
          label: row.label,
          total: row.total,
          discount: WindowEstimateMaterialPricing
              .aluminumFrameDiscountAcrossWindowsForBrandKey(
                doc: pricingDoc,
                materialType: materialType,
                windowEstimates: windowEstimates,
                brandKey: WindowEstimateMaterialPricing.aluminumCompanyToBrandId(
                  row.label,
                ),
              ),
        ),
    ];
    final totalAreaSqFt = windowEstimates.fold<double>(
      0,
      (runningArea, estimate) =>
          runningArea + WindowEstimateMaterialPricing.areaSqFt(estimate),
    );
    final budgetValues = brandBudgetRows
        .map((row) => row.total)
        .where((value) => value > 0)
        .toList();
    final minimumBudgetPkr = budgetValues.isEmpty
        ? null
        : budgetValues.reduce((a, b) => a < b ? a : b);
    final maximumBudgetPkr = budgetValues.isEmpty
        ? null
        : budgetValues.reduce((a, b) => a > b ? a : b);

    final doc = pw.Document();
    final count = windowNames.isEmpty ? 1 : windowNames.length;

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
                _buildEstimateTitleBand(
                  flowTitle: flowTitle,
                  estimateTitle: estimateTitle,
                ),
                pw.SizedBox(height: 10),
                _buildPricingBox(
                  selectionFieldLabel:
                      materialType.trim().toLowerCase() == 'upvc'
                      ? 'Material Origin'
                      : 'Selected Company',
                  selectionLabel: selectionLabel,
                  amountPkr: projectTotalPkr,
                  amountCaption: 'Selected Estimate Amount',
                ),
                pw.SizedBox(height: 12),
                pw.Text(
                  'Brand Budget Comparison',
                  style: pw.TextStyle(
                    fontSize: 17,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'All brands are priced for the combined window area after the configured aluminium frame discount.',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 10),
                _buildBrandBudgetTable(
                  rows: brandBudgetRows,
                  totalAreaSqFt: totalAreaSqFt,
                ),
                pw.SizedBox(height: 12),
                _buildBudgetRangeCard(
                  minimumBudgetPkr: minimumBudgetPkr,
                  maximumBudgetPkr: maximumBudgetPkr,
                ),
                pw.Spacer(),
                _buildFooter(),
              ],
            ),
          );
        },
      ),
    );

    for (var i = 0; i < count; i++) {
      final est = i < windowEstimates.length
          ? windowEstimates[i]
          : <String, dynamic>{};
      final windowTitle = _windowTitle(windowNames, i);
      final hints =
          perWindowImageUriHints != null && i < perWindowImageUriHints.length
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
        maxCount: product.imageUris.length,
      );
      final firstPageImageBytes = imageBytes.take(_maxGridImages).toList();
      final specRows = _specRowsForWindow(est: est, materialType: materialType);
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
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: pw.BoxDecoration(
                      color: const PdfColor.fromInt(0xFFEAF4EF),
                      borderRadius: pw.BorderRadius.circular(8),
                      border: pw.Border.all(
                        color: const PdfColor.fromInt(0xFFD6E4DC),
                        width: 0.8,
                      ),
                    ),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Container(
                          width: 4,
                          height: 34,
                          decoration: pw.BoxDecoration(
                            color: _borderColor,
                            borderRadius: pw.BorderRadius.circular(2),
                          ),
                        ),
                        pw.SizedBox(width: 10),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              flowTitle,
                              style: pw.TextStyle(
                                fontSize: 16,
                                fontWeight: pw.FontWeight.bold,
                                color: _borderColor,
                              ),
                            ),
                            if (estimateTitle.trim().isNotEmpty) ...[
                              pw.SizedBox(height: 3),
                              pw.Text(
                                estimateTitle.trim(),
                                style: const pw.TextStyle(
                                  fontSize: 10,
                                  color: PdfColors.grey700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildWindowSketchLayout(
                    windowTitle: windowTitle,
                    dimensions: est,
                    specRows: specRows,
                    imageBytes: firstPageImageBytes,
                    selectedDesignTitle: product.title,
                    selectedDesignDescription: product.description,
                  ),
                  pw.Spacer(),
                  _buildFooter(),
                ],
              ),
            );
          },
        ),
      );

      for (
        var start = _maxGridImages;
        start < imageBytes.length;
        start += _maxGridImages
      ) {
        final end = (start + _maxGridImages)
            .clamp(0, imageBytes.length)
            .toInt();
        final continuedImageBytes = imageBytes.sublist(start, end);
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
                      'Design Reference Views',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: _borderColor,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '$windowTitle - continued gallery views',
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 16),
                    _buildImageGrid(continuedImageBytes),
                    pw.Spacer(),
                    _buildFooter(),
                  ],
                ),
              );
            },
          ),
        );
      }
    }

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
                pw.SizedBox(height: 18),
                pw.Text(
                  'Payment Instructions',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    color: _borderColor,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Use the official company account below for this Windows estimate.',
                  style: const pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 16),
                _buildPaymentAmountCard(projectTotalPkr),
                pw.SizedBox(height: 14),
                _buildPaymentDetailsCard(),
                pw.SizedBox(height: 14),
                _buildPaymentInstructionNote(),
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
    final product =
        results[3]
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
        border: pw.Border.all(color: _borderColor, width: 1),
        borderRadius: pw.BorderRadius.circular(8),
        color: _borderColor,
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
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColor.fromInt(0xFFD6E4DC),
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  selectionLabel,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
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
                    color: const PdfColor.fromInt(0xFFD6E4DC),
                  ),
                ),
                pw.Text(
                  amountCaption,
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColor.fromInt(0xFFEAF4EF),
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  _formatPkr(amountPkr),
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPaymentAmountCard(double? amountPkr) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: pw.BoxDecoration(
        color: _borderColor,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'AMOUNT TO PAY',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColor.fromInt(0xFFD6E4DC),
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  _formatPkr(amountPkr),
                  style: pw.TextStyle(
                    fontSize: 17,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ],
            ),
          ),
          pw.Text(
            'WINDOWS ESTIMATE',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: const PdfColor.fromInt(0xFFEAF4EF),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPaymentDetailsCard() {
    return pw.Container(
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFF5F9F7),
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFD6E4DC)),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFEAF4EF),
              border: pw.Border(
                bottom: pw.BorderSide(
                  color: PdfColor.fromInt(0xFFD6E4DC),
                  width: 0.8,
                ),
              ),
            ),
            child: pw.Text(
              'Official bank account',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: _borderColor,
              ),
            ),
          ),
          _paymentDetailRow('Bank Name', CompanyPaymentDetails.bankName),
          _paymentDetailRow(
            'Account Title',
            CompanyPaymentDetails.accountTitle,
          ),
          _paymentDetailRow(
            'Account Number',
            CompanyPaymentDetails.accountNumber,
          ),
          _paymentDetailRow('IBAN', CompanyPaymentDetails.iban),
        ],
      ),
    );
  }

  static pw.Widget _paymentDetailRow(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 100,
            child: pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPaymentInstructionNote() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFEAF4EF),
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFD6E4DC)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Next step',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: _borderColor,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            CompanyPaymentDetails.instructions,
            style: const pw.TextStyle(
              fontSize: 10.5,
              color: PdfColors.grey800,
              lineSpacing: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildWindowSketchLayout({
    required String windowTitle,
    required Map<String, dynamic> dimensions,
    required List<({String label, String value})> specRows,
    required List<Uint8List> imageBytes,
    required String selectedDesignTitle,
    required String selectedDesignDescription,
  }) {
    final widthLabel = _feetLabel(dimensions['width']);
    final heightLabel = _feetLabel(dimensions['height']);
    final areaLabel =
        '${WindowEstimateMaterialPricing.areaSqFt(dimensions).toStringAsFixed(2)} sq ft';

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Text(
                windowTitle,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Text(
              'SELECTED CONFIGURATION',
              style: pw.TextStyle(
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
                color: _borderColor,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 6,
              child: _buildDimensionedWindow(
                widthLabel: widthLabel,
                heightLabel: heightLabel,
                areaLabel: areaLabel,
              ),
            ),
            pw.SizedBox(width: 10),
            pw.Expanded(
              flex: 3,
              child: _buildSelectedDesignPreview(
                imageBytes: imageBytes,
                title: selectedDesignTitle,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Selected Specifications',
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: _borderColor,
          ),
        ),
        pw.SizedBox(height: 6),
        _buildSpecsTable(specRows),
        if (selectedDesignDescription.trim().isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Text(
            selectedDesignDescription.trim(),
            maxLines: 2,
            style: const pw.TextStyle(
              fontSize: 8.5,
              color: PdfColors.grey700,
              lineSpacing: 1.2,
            ),
          ),
        ],
      ],
    );
  }

  static pw.Widget _buildDimensionedWindow({
    required String widthLabel,
    required String heightLabel,
    required String areaLabel,
  }) {
    const frameColor = PdfColor.fromInt(0xFF334E45);
    const lineColor = PdfColor.fromInt(0xFF7AA58F);
    return pw.Container(
      height: 214,
      padding: const pw.EdgeInsets.fromLTRB(10, 9, 10, 8),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFF7FAF8),
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFD6E4DC)),
        borderRadius: pw.BorderRadius.circular(_cornerRadius),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(
            'DIMENSIONED FRAME',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _borderColor,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Expanded(
            child: pw.Stack(
              children: [
                pw.Positioned(
                  left: 30,
                  top: 18,
                  right: 8,
                  bottom: 22,
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      color: const PdfColor.fromInt(0xFFEAF4EF),
                      border: pw.Border.all(color: frameColor, width: 2),
                    ),
                    child: pw.Row(
                      children: [
                        pw.Expanded(
                          child: pw.Container(
                            decoration: const pw.BoxDecoration(
                              border: pw.Border(
                                right: pw.BorderSide(
                                  color: frameColor,
                                  width: 1.2,
                                ),
                              ),
                            ),
                            child: pw.Center(
                              child: pw.Text(
                                '1',
                                style: pw.TextStyle(
                                  fontSize: 16,
                                  fontWeight: pw.FontWeight.bold,
                                  color: lineColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Center(
                            child: pw.Text(
                              '2',
                              style: pw.TextStyle(
                                fontSize: 16,
                                fontWeight: pw.FontWeight.bold,
                                color: lineColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.Positioned(
                  left: 30,
                  top: 2,
                  right: 8,
                  child: _dimensionLine(widthLabel, horizontal: true),
                ),
                pw.Positioned(
                  left: 0,
                  top: 18,
                  bottom: 22,
                  child: _dimensionLine(heightLabel, horizontal: false),
                ),
                pw.Positioned(
                  left: 30,
                  right: 8,
                  bottom: 2,
                  child: pw.Text(
                    areaLabel,
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _dimensionLine(String label, {required bool horizontal}) {
    final line = pw.Container(
      color: const PdfColor.fromInt(0xFF7AA58F),
      width: horizontal ? null : 0.8,
      height: horizontal ? 0.8 : null,
    );
    if (horizontal) {
      return pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text('<', style: const pw.TextStyle(fontSize: 8)),
          pw.Expanded(child: line),
          pw.Text('>', style: const pw.TextStyle(fontSize: 8)),
          pw.SizedBox(width: 4),
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _borderColor,
            ),
          ),
        ],
      );
    }
    return pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: [
        pw.Text('^', style: const pw.TextStyle(fontSize: 8)),
        pw.Expanded(child: line),
        pw.Text('v', style: const pw.TextStyle(fontSize: 8)),
        pw.SizedBox(height: 3),
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: _borderColor,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildSelectedDesignPreview({
    required List<Uint8List> imageBytes,
    required String title,
  }) {
    final image = imageBytes.isEmpty
        ? pw.Container(
            alignment: pw.Alignment.center,
            color: const PdfColor.fromInt(0xFFF1F5F3),
            child: pw.Text(
              'No preview',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          )
        : pw.Image(pw.MemoryImage(imageBytes.first), fit: pw.BoxFit.cover);
    return pw.Container(
      height: 214,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFD6E4DC)),
        borderRadius: pw.BorderRadius.circular(_cornerRadius),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(
            'SELECTED BY USER',
            style: pw.TextStyle(
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
              color: _borderColor,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Expanded(
            child: pw.ClipRRect(
              horizontalRadius: 6,
              verticalRadius: 6,
              child: image,
            ),
          ),
          if (title.trim().isNotEmpty) ...[
            pw.SizedBox(height: 5),
            pw.Text(
              title.trim(),
              maxLines: 2,
              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ],
      ),
    );
  }

  static String _feetLabel(dynamic raw) {
    final value = WindowEstimateMaterialPricing.parseFeet('$raw');
    return value > 0 ? '${value.toStringAsFixed(2)} ft' : '—';
  }

  static pw.Widget _buildEstimateTitleBand({
    required String flowTitle,
    required String estimateTitle,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFEAF4EF),
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(
          color: const PdfColor.fromInt(0xFFD6E4DC),
          width: 0.8,
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            width: 4,
            height: 34,
            decoration: pw.BoxDecoration(
              color: _borderColor,
              borderRadius: pw.BorderRadius.circular(2),
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                flowTitle,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: _borderColor,
                ),
              ),
              if (estimateTitle.trim().isNotEmpty) ...[
                pw.SizedBox(height: 3),
                pw.Text(
                  estimateTitle.trim(),
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildBrandBudgetTable({
    required List<({String label, double total})> rows,
    required double totalAreaSqFt,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderColor, width: 1),
        borderRadius: pw.BorderRadius.circular(_cornerRadius),
      ),
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
        columnWidths: {
          0: const pw.FlexColumnWidth(2.3),
          1: const pw.FlexColumnWidth(1.5),
          2: const pw.FlexColumnWidth(2.4),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFEAF4EF),
            ),
            children: [
              _budgetTableCell('Brand / Origin', bold: true),
              _budgetTableCell('Total Area', bold: true),
              _budgetTableCell('Amount After Discount', bold: true),
            ],
          ),
          for (var i = 0; i < rows.length; i++)
            pw.TableRow(
              decoration: pw.BoxDecoration(
                color: i.isEven
                    ? PdfColors.white
                    : const PdfColor.fromInt(0xFFF7FAF8),
              ),
              children: [
                _budgetTableCell(rows[i].label),
                _budgetTableCell('${totalAreaSqFt.toStringAsFixed(2)} sq ft'),
                _budgetTableCell(_formatPkr(rows[i].total), bold: true),
              ],
            ),
        ],
      ),
    );
  }

  static pw.Widget _budgetTableCell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _buildBudgetRangeCard({
    required double? minimumBudgetPkr,
    required double? maximumBudgetPkr,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: pw.BoxDecoration(
        color: _borderColor,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'BUDGET RANGE',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColor.fromInt(0xFFD6E4DC),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${_formatPkr(minimumBudgetPkr)} - ${_formatPkr(maximumBudgetPkr)}',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'MIN',
                style: const pw.TextStyle(
                  fontSize: 7,
                  color: PdfColor.fromInt(0xFFD6E4DC),
                ),
              ),
              pw.Text(
                _formatPkr(minimumBudgetPkr),
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'MAX',
                style: const pw.TextStyle(
                  fontSize: 7,
                  color: PdfColor.fromInt(0xFFD6E4DC),
                ),
              ),
              pw.Text(
                _formatPkr(maximumBudgetPkr),
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ],
          ),
        ],
      ),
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
    final watermarkSize = contentWidth * 0.58;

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
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(
            color: PdfColor.fromInt(0xFFD6E4DC),
            width: 0.8,
          ),
        ),
      ),
      child: pw.Row(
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
      ),
    );
  }

  static pw.Widget _headerMetaLine(String label, String value) {
    return pw.RichText(
      text: pw.TextSpan(
        children: [
          pw.TextSpan(
            text: '$label: ',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.TextSpan(text: value, style: const pw.TextStyle(fontSize: 10)),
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
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 3,
              ),
              child: pw.SizedBox(),
            ),
          );
        }
      }
      tableRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: (i ~/ _specTableColumns).isEven
                ? PdfColors.white
                : const PdfColor.fromInt(0xFFF5F9F7),
          ),
          children: cells,
        ),
      );
    }

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderColor, width: 1),
        borderRadius: pw.BorderRadius.circular(_cornerRadius),
        color: PdfColors.white,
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
            style: pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 1),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildDetailsSection({
    required String title,
    required String description,
  }) {
    final body = description.trim().isNotEmpty
        ? description.trim()
        : 'No details';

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
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
      ),
    );
  }

  static pw.Widget _buildImageGrid(List<Uint8List> imageBytes) {
    if (imageBytes.isEmpty) return pw.SizedBox.shrink();

    final contentWidth = PdfPageFormat.a4.width - (_pageMargin * 2);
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
        value: WindowEstimateMaterialPricing.frameColorLabel(est, materialType),
      ),
      (
        label: 'Glazing Type',
        value: WindowEstimateMaterialPricing.glazingLabel(est),
      ),
      (
        label: 'Glass Color',
        value: WindowEstimateMaterialPricing.glassColorLabel(est),
      ),
      (label: 'Window Type', value: _openingTypeLabel(est)),
      (
        label: 'Glass Type',
        value: glassTypeRaw.isEmpty
            ? '—'
            : _glassTypeSummaryDisplay(glassTypeRaw),
      ),
      (
        label: 'Glass Thickness',
        value: (est['glass_thickness'] ?? '—').toString().trim().isEmpty
            ? '—'
            : (est['glass_thickness'] ?? '—').toString().trim(),
      ),
      (
        label: WindowEstimateMaterialPricing.meshLabel(est) ?? 'Mesh',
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

  static Future<({String title, String description, List<String> imageUris})>
  _loadProductContext(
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
              onTimeout: () => throw TimeoutException(
                'Image download timed out after 20 seconds',
              ),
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

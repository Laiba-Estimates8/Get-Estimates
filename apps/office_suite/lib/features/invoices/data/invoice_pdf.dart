import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/invoice.dart';

String invoiceMoney(int value) =>
    'PKR ${NumberFormat('#,##0.00', 'en_PK').format(value / 100)}';

/// Homeowner estimate visual tokens and the same bundled brand assets.
class InvoicePdf {
  static const green = PdfColor.fromInt(0xFF4C8F70);
  static const border = PdfColor.fromInt(0xFFD6E4DC);
  static const tint = PdfColor.fromInt(0xFFEAF4EF);

  static Future<Uint8List> buildReceipt(
    OfficeInvoice invoice,
    InvoiceEvent payment,
  ) async {
    final receipt = payment.receipt!;
    final logo = pw.MemoryImage(
      (await rootBundle.load('assets/images/invoice_logo.png')).buffer
          .asUint8List(),
    );
    final doc = pw.Document(
      title: receipt.reference,
      author: invoice.details.issuerName,
    );
    final rows = <(String, String)>[
      ('Invoice number', invoice.number),
      ('Receipt reference', receipt.reference),
      ('Customer', invoice.details.customerName),
      ('Payment date', payment.paymentDate),
      ('Payment method', payment.method.replaceAll('_', ' ')),
      if (payment.reference.isNotEmpty)
        ('Transaction reference', payment.reference),
      for (final entry in receipt.allocations)
        (
          entry.milestoneNumber == null
              ? 'Applied to ${entry.percent}% milestone'
              : 'Applied to milestone ${entry.milestoneNumber} (${entry.percent}%)',
          invoiceMoney(entry.amountMinor),
        ),
      ('Payment received', invoiceMoney(payment.amountMinor)),
      (
        'Total received after this payment',
        invoiceMoney(receipt.paidToDateMinor),
      ),
      ('Remaining invoice balance', invoiceMoney(receipt.balanceMinor)),
      if (receipt.nextAmountMinor case final next?)
        ('Next milestone balance', invoiceMoney(next)),
      if (receipt.nextDueDate case final due?) ('Next payment due', due),
      (
        'Invoice status after this payment',
        receipt.balanceMinor == 0 ? 'Paid in full' : 'Part paid',
      ),
    ];
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => [
          pw.Image(logo, width: 140, height: 58, fit: pw.BoxFit.contain),
          pw.SizedBox(height: 16),
          pw.Container(
            width: double.infinity,
            color: tint,
            padding: const pw.EdgeInsets.all(16),
            child: pw.Text(
              'PAYMENT RECEIPT',
              style: pw.TextStyle(
                color: green,
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Table(
            columnWidths: const {
              0: pw.FlexColumnWidth(2),
              1: pw.FlexColumnWidth(3),
            },
            border: pw.TableBorder(
              horizontalInside: const pw.BorderSide(color: border),
            ),
            children: [
              for (final (label, value) in rows)
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        label,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(value),
                    ),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('Issued by ${invoice.details.issuerName}'),
        ],
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> build(
    InvoiceDraft draft, {
    OfficeInvoice? invoice,
    List<InvoiceEvent> events = const [],
  }) async {
    final logo = pw.MemoryImage(
      (await rootBundle.load('assets/images/invoice_logo.png')).buffer
          .asUint8List(),
    );
    final watermark = pw.MemoryImage(
      (await rootBundle.load('assets/images/invoice_watermark.png')).buffer
          .asUint8List(),
    );
    final document = pw.Document(
      title: invoice?.number ?? 'Invoice preview',
      author: draft.issuerName,
    );
    final details = <(String, String)>[
      if (invoice?.status == 'void')
        ('Cancellation Reason', invoice!.voidReason),
      if (draft.notes.trim().isNotEmpty) ('Notes', draft.notes),
      if (draft.terms.trim().isNotEmpty) ('Payment Terms', draft.terms),
    ];
    // Keep brief details beside the totals. Longer text gets the full page
    // width so it can flow across pages independently of the totals card.
    final compactDetails =
        details.fold<int>(0, (sum, detail) => sum + detail.$2.length) <= 480 &&
        details.fold<int>(
              0,
              (sum, detail) => sum + '\n'.allMatches(detail.$2).length,
            ) <=
            8;
    final payments = events.where((event) => event.type == 'payment');
    final milestonePayments = _milestonePayments(draft, invoice);
    final showBankDetails =
        invoice == null ||
        (invoice.status != 'void' && invoice.balanceMinor > 0);
    pw.Widget text(
      String value, {
      bool bold = false,
      double size = 9,
      PdfColor? color,
      pw.TextAlign? align,
      pw.TextOverflow? overflow,
    }) => pw.Text(
      value,
      textAlign: align,
      overflow: overflow,
      style: pw.TextStyle(
        fontSize: size,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: color,
      ),
    );
    pw.Widget cell(String value, {bool bold = false, pw.TextAlign? align}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.all(7),
          child: text(value, bold: bold, size: 8, align: align),
        );
    pw.Widget amount(String label, int value, {bool bold = false}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4),
          child: pw.Row(
            children: [
              pw.Expanded(child: text(label, bold: bold)),
              text(invoiceMoney(value), bold: bold),
            ],
          ),
        );
    document.addPage(
      pw.MultiPage(
        maxPages: 50,
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          buildBackground: (_) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Center(
              child: pw.Opacity(
                opacity: .055,
                child: pw.Image(
                  watermark,
                  width: 400,
                  height: 400,
                  fit: pw.BoxFit.contain,
                ),
              ),
            ),
          ),
        ),
        header: (_) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: border, width: .8)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Image(logo, width: 165, height: 48, fit: pw.BoxFit.contain),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    text(
                      invoice?.number ?? 'PREVIEW - NOT ISSUED',
                      bold: true,
                      color: green,
                      size: 12,
                    ),
                    pw.SizedBox(height: 4),
                    text('Date: ${draft.invoiceDate}'),
                    text('Full Name: ${draft.customerName}'),
                    text('Contact: ${draft.customerPhone}'),
                  ],
                ),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 12),
          child: pw.Column(
            children: [
              if (showBankDetails)
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: border),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      text(
                        'Bank Transfer Details',
                        bold: true,
                        color: green,
                        size: 10,
                      ),
                      pw.SizedBox(height: 5),
                      text(draft.bankDetails),
                    ],
                  ),
                ),
              pw.Divider(color: border),
              text(
                'This is a system-generated invoice. No signature is required. | Page ${context.pageNumber} of ${context.pagesCount}',
                size: 8,
                color: PdfColors.grey700,
              ),
            ],
          ),
        ),
        build: (_) => [
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: tint,
              border: pw.Border.all(color: border, width: .8),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              children: [
                pw.Container(width: 4, height: 34, color: green),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      text(
                        invoice?.status == 'void'
                            ? 'INVOICE - CANCELLED'
                            : 'INVOICE',
                        bold: true,
                        size: 16,
                        color: green,
                      ),
                      if (draft.categories.isNotEmpty) ...[
                        pw.SizedBox(height: 3),
                        text(
                          draft.categories.join(', '),
                          size: 10,
                          color: PdfColors.grey700,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: green),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      text('BILL TO', bold: true, color: green),
                      pw.SizedBox(height: 5),
                      text(draft.customerName, bold: true, size: 11),
                      if (draft.customerPhone.isNotEmpty)
                        text(draft.customerPhone),
                      if (draft.customerAddress.isNotEmpty)
                        text('Site address: ${draft.customerAddress}'),
                    ],
                  ),
                ),
                pw.SizedBox(width: 20),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      text('ISSUED BY', bold: true, color: green),
                      pw.SizedBox(height: 5),
                      text(draft.issuerName, bold: true),
                      text(draft.issuerContact),
                      pw.SizedBox(height: 6),
                      if (invoice?.milestones.isNotEmpty == true) ...[
                        if (invoice!.activeDueDate case final due?)
                          text('Next milestone due: $due', bold: true),
                      ] else
                        text(
                          '${draft.milestoneDays == null ? 'Due date' : 'First milestone due'}: ${draft.dueDate}',
                          bold: true,
                        ),
                      if (draft.quotationReference.isNotEmpty)
                        text('Quotation: ${draft.quotationReference}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          text('Invoice Details', bold: true, color: green, size: 13),
          pw.SizedBox(height: 6),
          pw.Table(
            border: pw.TableBorder.all(color: border, width: .5),
            columnWidths: {
              0: const pw.FixedColumnWidth(32),
              1: const pw.FlexColumnWidth(3),
              2: const pw.FlexColumnWidth(.8),
              3: const pw.FlexColumnWidth(1.4),
              4: const pw.FlexColumnWidth(1.5),
            },
            children: [
              pw.TableRow(
                repeat: true,
                decoration: const pw.BoxDecoration(color: tint),
                children: [
                  for (final label in [
                    '#',
                    'Description / Specifications',
                    'Qty',
                    'Rate (PKR)',
                    'Amount (PKR)',
                  ])
                    cell(label, bold: true),
                ],
              ),
              ...draft.items.indexed.map(
                (entry) => pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: entry.$1.isEven
                        ? PdfColors.white
                        : const PdfColor.fromInt(0xFFF5F9F7),
                  ),
                  children: [
                    cell('${entry.$1 + 1}'),
                    cell(entry.$2.description),
                    cell(
                      [
                        NumberFormat('0.###')
                            .format(entry.$2.quantityMilli / 1000),
                        if (entry.$2.unit.isNotEmpty && entry.$2.unit != 'pcs')
                          entry.$2.unit,
                      ].join(' '),
                    ),
                    cell(invoiceMoney(entry.$2.rateMinor).substring(4)),
                    cell(invoiceMoney(entry.$2.amountMinor).substring(4)),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: compactDetails
                    ? pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          for (final (label, value) in details) ...[
                            text(label, bold: true, color: green, size: 10),
                            pw.SizedBox(height: 4),
                            text(value),
                            pw.SizedBox(height: 10),
                          ],
                        ],
                      )
                    : pw.SizedBox(),
              ),
              pw.SizedBox(width: 18),
              pw.SizedBox(
                width: 225,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: tint,
                    border: pw.Border.all(color: border),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          text(
                            'Invoice Summary',
                            bold: true,
                            size: 11,
                            color: green,
                          ),
                          text(
                            switch (invoice?.status) {
                              'paid' => 'Paid',
                              'partial' => 'Part paid',
                              'void' => 'Cancelled',
                              _ => 'Unpaid',
                            },
                            bold: true,
                            size: 8,
                            color: green,
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 5),
                      amount('Subtotal', draft.subtotalMinor),
                      amount('Discount', -draft.discountMinor),
                      amount(
                        'Tax (${(draft.taxBps / 100).toStringAsFixed(2)}%)',
                        draft.taxMinor,
                      ),
                      pw.Divider(color: border),
                      amount('Invoice total', draft.totalMinor, bold: true),
                      if ((invoice?.paidMinor ?? 0) > 0 &&
                          milestonePayments.isNotEmpty)
                        text('Remaining payments', bold: true, color: green),
                      for (final (index, milestone)
                          in milestonePayments.indexed)
                        amount(
                          '${_paymentOrdinal(index + 1)} Payment '
                          '(${_remainingPercent(milestone, draft.totalMinor)})'
                          '${milestone.balanceMinor == 0 ? ' - Paid' : ''}',
                          milestone.balanceMinor,
                        ),
                      if (invoice != null) ...[
                        amount('Paid', invoice.paidMinor),
                        pw.Container(
                          margin: const pw.EdgeInsets.only(top: 4),
                          padding: const pw.EdgeInsets.symmetric(horizontal: 8),
                          decoration: pw.BoxDecoration(
                            color: border,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: amount(
                            invoice.status == 'void'
                                ? 'Cancelled amount'
                                : 'Balance due',
                            invoice.balanceMinor,
                            bold: true,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (!compactDetails)
            for (final (label, value) in details) ...[
              pw.NewPage(freeSpace: 48),
              pw.SizedBox(height: 12),
              text(label, bold: true, color: green, size: 10),
              pw.SizedBox(height: 4),
              text(value, overflow: pw.TextOverflow.span),
            ],
          if (payments.isNotEmpty) ...[
            pw.NewPage(freeSpace: 86),
            pw.SizedBox(height: 16),
            text('Payment History', bold: true, color: green, size: 13),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: border, width: .5),
              columnWidths: {
                0: const pw.FixedColumnWidth(74),
                1: const pw.FixedColumnWidth(86),
                2: const pw.FlexColumnWidth(),
                3: const pw.FixedColumnWidth(108),
              },
              children: [
                pw.TableRow(
                  repeat: true,
                  decoration: const pw.BoxDecoration(color: tint),
                  children: [
                    cell('Date', bold: true),
                    cell('Method', bold: true),
                    cell('Reference / Note', bold: true),
                    cell('Amount', bold: true, align: pw.TextAlign.right),
                  ],
                ),
                for (final event in payments)
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.white),
                    children: [
                      cell(event.paymentDate),
                      cell(event.method.replaceAll('_', ' ')),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(7),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            if (event.reference.trim().isNotEmpty)
                              text(
                                event.reference.replaceAll(RegExp(r'\s+'), ' '),
                                bold: true,
                                size: 8,
                              ),
                            if (event.note.trim().isNotEmpty)
                              text(
                                event.note.replaceAll(RegExp(r'\s+'), ' '),
                                size: 8,
                                color: PdfColors.grey700,
                              ),
                          ],
                        ),
                      ),
                      cell(
                        invoiceMoney(event.amountMinor),
                        align: pw.TextAlign.right,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
    return document.save();
  }

  static List<InvoiceMilestone> _milestonePayments(
    InvoiceDraft draft,
    OfficeInvoice? invoice,
  ) {
    if (invoice == null) {
      return [
        for (final (index, amount) in draft.milestoneAmounts.indexed)
          InvoiceMilestone(draft.milestonePercentages[index], amount, 0, null),
      ];
    }
    if (invoice.milestones.isNotEmpty) return invoice.milestones;

    // Older invoices store the split in their terms and only track total paid.
    var unallocatedPaid = invoice.paidMinor;
    return invoice.termMilestones.map((milestone) {
      final applied = unallocatedPaid.clamp(0, milestone.amountMinor);
      unallocatedPaid -= applied;
      return InvoiceMilestone(
        milestone.percent,
        milestone.amountMinor,
        applied,
        null,
      );
    }).toList();
  }

  static String _remainingPercent(InvoiceMilestone milestone, int totalMinor) {
    if (milestone.paidMinor == 0 || milestone.balanceMinor == 0) {
      return '${milestone.percent}%';
    }
    final percent = milestone.balanceMinor * 100 / totalMinor;
    final formatted = NumberFormat('0.##', 'en_PK').format(percent);
    return formatted == '0' ? '<0.01%' : '$formatted%';
  }

  static String _paymentOrdinal(int number) => switch (number) {
    1 => '1st',
    2 => '2nd',
    3 => '3rd',
    _ => '${number}th',
  };
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/features/invoices/data/invoice_pdf.dart';
import 'package:office_suite/features/invoices/domain/invoice.dart';

InvoiceDraft pdfFixture(int count, {String? terms}) => InvoiceDraft(
  customerName: 'Test Customer',
  customerPhone: '0300 0000000',
  customerAddress: 'House 24, Example Street, Lahore',
  project: 'Aluminium windows - supply & installation',
  quotationReference: 'EST-2026-024',
  issuerName: 'Get Estimates',
  issuerContact: 'Lahore, Pakistan',
  invoiceDate: '2026-11-07',
  dueDate: '2026-11-22',
  items: List.generate(
    count,
    (index) => InvoiceLine(
      description:
          'Aluminium sliding window with clear glass, powder coated frame, hardware and installation. Opening ${index + 1}.',
      unit: 'sq ft',
      quantityMilli: 1250,
      rateMinor: 10050,
    ),
  ),
  discountMinor: 100,
  taxBps: 1750,
  notes: 'Please quote the invoice number with your payment.',
  terms: terms ?? 'Payment is due by the due date. Please retain your bank transaction reference.',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Homeowner themed invoice renders with payment history and 100-item pagination', () async {
    final output = Directory('../../output/pdf/office-invoices-2026-11-07')
      ..createSync(recursive: true);
    final draft = pdfFixture(2);
    final invoice = OfficeInvoice(
      id: 'test-invoice-request-001',
      number: 'GE-INV-000001',
      sequence: 1,
      details: draft,
      status: 'partial',
      paidMinor: 1000,
      createdBy: 'test-user',
      createdAt: DateTime(2026, 11, 7),
      voidReason: '',
    );
    final bytes = await InvoicePdf.build(
      draft,
      invoice: invoice,
      events: [
        InvoiceEvent(
          type: 'payment',
          actorUid: 'test-user',
          createdAt: DateTime(2026, 11, 8),
          amountMinor: 1000,
          paymentDate: '2026-11-08',
          method: 'bank_transfer',
          reference: 'TXN-TEST',
          note: 'Advance payment',
        ),
      ],
    );
    File('${output.path}/Invoice-Homeowner-Theme-Sample.pdf')
        .writeAsBytesSync(bytes);
    final long = await InvoicePdf.build(
      pdfFixture(
        100,
        terms:
            '${List.filled(90, 'Payment reference').join('\n')}\nEnd of payment terms.',
      ),
    );
    File('${output.path}/Invoice-100-Items-Preview.pdf').writeAsBytesSync(long);
    expect(bytes.take(4), [37, 80, 68, 70]);
    expect(long.length, greaterThan(bytes.length));
  });
}

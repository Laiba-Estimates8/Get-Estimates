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
  test('a saved milestone payment renders its receipt PDF', () async {
    const draft = InvoiceDraft(
      customerName: 'Milestone Preview Customer',
      customerPhone: '',
      customerAddress: 'Demo site, Lahore',
      project: '',
      quotationReference: '',
      issuerName: invoiceIssuer,
      issuerContact: '',
      invoiceDate: '2026-11-09',
      dueDate: '2026-11-10',
      items: [
        InvoiceLine(
          description: 'Window installation',
          unit: 'pcs',
          quantityMilli: 1000,
          rateMinor: 10000000,
        ),
      ],
      discountMinor: 0,
      taxBps: 0,
      notes: '',
      terms: '',
      milestoneDays: 3,
      milestonePercentages: [50, 25, 25],
    );
    final invoice = OfficeInvoice(
      id: 'receipt-pdf-test-invoice',
      number: 'GE-INV-5824001',
      sequence: 1,
      details: draft,
      status: 'partial',
      paidMinor: 7500000,
      createdBy: 'test-user',
      createdAt: DateTime(2026, 11, 9),
      voidReason: '',
    );
    final bytes = await InvoicePdf.buildReceipt(
      invoice,
      const InvoiceEvent(
        type: 'payment',
        actorUid: 'test-user',
        createdAt: null,
        amountMinor: 7500000,
        paymentDate: '2026-11-10',
        method: 'bank_transfer',
        reference: 'LOCAL-DEMO',
        note: '',
        receipt: InvoicePaymentReceipt(
          reference: 'GE-INV-5824001-P6DE02AF27C',
          paidToDateMinor: 7500000,
          balanceMinor: 2500000,
          allocations: [
            (milestoneNumber: 1, percent: 50, amountMinor: 5000000),
            (milestoneNumber: 2, percent: 25, amountMinor: 2500000),
          ],
          nextDueDate: '2026-11-13',
          nextAmountMinor: 2500000,
        ),
      ),
    );
    final output = Directory('../../output/pdf/office-invoice-milestones')
      ..createSync(recursive: true);
    File('${output.path}/Payment-Receipt-Sample.pdf').writeAsBytesSync(bytes);
    expect(bytes.take(4), [37, 80, 68, 70]);
  });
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

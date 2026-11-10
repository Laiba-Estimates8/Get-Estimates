import 'dart:typed_data';

import 'invoice.dart';

abstract interface class InvoiceRepository {
  Stream<InvoiceRecords> watchRecords();
  Stream<List<InvoiceEvent>> watchEvents(String invoiceId);
  Future<Uint8List> loadQuotation(String invoiceId, int size);
  Future<InvoiceResult<IssuedInvoice>> issue(
    InvoiceDraft draft,
    String requestId,
  );
  Future<InvoiceResult<void>> edit(
    OfficeInvoice original,
    InvoiceDraft draft,
    String reason,
    String requestId,
  );
  Future<InvoiceResult<InvoiceEvent>> recordPayment({
    required String invoiceId,
    required String requestId,
    required int amountMinor,
    required String paymentDate,
    required String method,
    required String reference,
    required String note,
  });
  Future<InvoiceResult<void>> cancel(String invoiceId, String reason);
  Future<InvoiceResult<void>> setMilestoneDueDate(
    String invoiceId,
    int milestoneNumber,
    String dueDate,
  );
  Future<InvoiceResult<void>> recordResponse(
    String invoiceId,
    String requestId,
    String response,
  );
}

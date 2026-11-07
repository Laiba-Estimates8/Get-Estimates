import 'invoice.dart';

abstract interface class InvoiceRepository {
  Stream<InvoiceRecords> watchRecords();
  Stream<List<InvoiceEvent>> watchEvents(String invoiceId);
  Future<InvoiceResult<IssuedInvoice>> issue(
    InvoiceDraft draft,
    String requestId,
  );
  Future<InvoiceResult<void>> recordPayment({
    required String invoiceId,
    required String requestId,
    required int amountMinor,
    required String paymentDate,
    required String method,
    required String reference,
    required String note,
  });
  Future<InvoiceResult<void>> cancel(String invoiceId, String reason);
}

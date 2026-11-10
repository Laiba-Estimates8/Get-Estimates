import 'dart:typed_data';

import 'invoice.dart';
import 'invoice_repository.dart';

class WatchInvoiceRecords {
  const WatchInvoiceRecords(this.repository);
  final InvoiceRepository repository;
  Stream<InvoiceRecords> call() => repository.watchRecords();
}

class WatchInvoiceEvents {
  const WatchInvoiceEvents(this.repository);
  final InvoiceRepository repository;
  Stream<List<InvoiceEvent>> call(String id) => repository.watchEvents(id);
}

class IssueOfficeInvoice {
  const IssueOfficeInvoice(this.repository);
  final InvoiceRepository repository;
  Future<InvoiceResult<IssuedInvoice>> call(
    InvoiceDraft draft,
    String requestId,
  ) => repository.issue(draft, requestId);
}

class EditOfficeInvoice {
  const EditOfficeInvoice(this.repository);
  final InvoiceRepository repository;
  Future<InvoiceResult<void>> call(
    OfficeInvoice original,
    InvoiceDraft draft,
    String reason,
    String requestId,
  ) => repository.edit(original, draft, reason, requestId);
}

class LoadInvoiceQuotation {
  const LoadInvoiceQuotation(this.repository);
  final InvoiceRepository repository;
  Future<Uint8List> call(String id, int size) =>
      repository.loadQuotation(id, size);
}

class RecordOfficeInvoicePayment {
  const RecordOfficeInvoicePayment(this.repository);
  final InvoiceRepository repository;
  Future<InvoiceResult<InvoiceEvent>> call({
    required String invoiceId,
    required String requestId,
    required int amountMinor,
    required String paymentDate,
    required String method,
    required String reference,
    required String note,
  }) => repository.recordPayment(
    invoiceId: invoiceId,
    requestId: requestId,
    amountMinor: amountMinor,
    paymentDate: paymentDate,
    method: method,
    reference: reference,
    note: note,
  );
}

class SetOfficeInvoiceMilestoneDueDate {
  const SetOfficeInvoiceMilestoneDueDate(this.repository);
  final InvoiceRepository repository;
  Future<InvoiceResult<void>> call(
    String id,
    int milestoneNumber,
    String dueDate,
  ) => repository.setMilestoneDueDate(id, milestoneNumber, dueDate);
}

class CancelOfficeInvoice {
  const CancelOfficeInvoice(this.repository);
  final InvoiceRepository repository;
  Future<InvoiceResult<void>> call(String id, String reason) =>
      repository.cancel(id, reason);
}

class RecordOfficeInvoiceResponse {
  const RecordOfficeInvoiceResponse(this.repository);
  final InvoiceRepository repository;
  Future<InvoiceResult<void>> call(
    String id,
    String requestId,
    String response,
  ) => repository.recordResponse(id, requestId, response);
}

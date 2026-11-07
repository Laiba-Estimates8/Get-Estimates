/// Currency values are PKR paisa; quantities use three decimal places.
class InvoiceLine {
  const InvoiceLine({
    required this.description,
    required this.unit,
    required this.quantityMilli,
    required this.rateMinor,
  });
  final String description, unit;
  final int quantityMilli, rateMinor;
  int get amountMinor => (quantityMilli * rateMinor + 500) ~/ 1000;
  Map<String, dynamic> toMap() => {
    'description': description,
    'unit': unit,
    'quantityMilli': quantityMilli,
    'rateMinor': rateMinor,
  };
}

class InvoiceDraft {
  const InvoiceDraft({
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.project,
    required this.quotationReference,
    required this.issuerName,
    required this.issuerContact,
    required this.invoiceDate,
    required this.dueDate,
    required this.items,
    required this.discountMinor,
    required this.taxBps,
    required this.notes,
    required this.terms,
  });
  final String customerName,
      customerPhone,
      customerAddress,
      project,
      quotationReference;
  final String issuerName, issuerContact, invoiceDate, dueDate, notes, terms;
  final List<InvoiceLine> items;
  final int discountMinor, taxBps;
  int get subtotalMinor => items.fold(0, (sum, line) => sum + line.amountMinor);
  int get taxMinor =>
      ((subtotalMinor - discountMinor) * taxBps + 5000) ~/ 10000;
  int get totalMinor => subtotalMinor - discountMinor + taxMinor;
  Map<String, dynamic> toMap() => {
    'customerName': customerName,
    'customerPhone': customerPhone,
    'customerAddress': customerAddress,
    'project': project,
    'quotationReference': quotationReference,
    'issuerName': issuerName,
    'issuerContact': issuerContact,
    'invoiceDate': invoiceDate,
    'dueDate': dueDate,
    'items': items.map((item) => item.toMap()).toList(),
    'discountMinor': discountMinor,
    'taxBps': taxBps,
    'notes': notes,
    'terms': terms,
  };
}

class OfficeInvoice {
  const OfficeInvoice({
    required this.id,
    required this.number,
    required this.sequence,
    required this.details,
    required this.status,
    required this.paidMinor,
    required this.createdBy,
    required this.createdAt,
    required this.voidReason,
    this.createdByName = 'Office staff',
  });
  final String id, number, status, createdBy, voidReason, createdByName;
  final int sequence, paidMinor;
  final DateTime? createdAt;
  final InvoiceDraft details;
  int get balanceMinor => details.totalMinor - paidMinor;
  String statusOn(DateTime today) {
    if (status == 'void') return 'Cancelled';
    if (status == 'paid') return 'Paid';
    final day =
        '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    if (details.dueDate.compareTo(day) < 0) return 'Overdue';
    return status == 'partial' ? 'Part paid' : 'Unpaid';
  }
}

class InvoiceEvent {
  const InvoiceEvent({
    required this.type,
    required this.actorUid,
    required this.createdAt,
    required this.amountMinor,
    required this.paymentDate,
    required this.method,
    required this.reference,
    required this.note,
    this.actorName = 'Office staff',
  });
  final String type, actorUid, actorName, paymentDate, method, reference, note;
  final DateTime? createdAt;
  final int amountMinor;
}

class InvoiceRecords {
  const InvoiceRecords(this.invoices, {this.fromCache = false});
  final List<OfficeInvoice> invoices;
  final bool fromCache;
}

enum InvoiceFailure { permission, unavailable, invalid, conflict, unknown }

sealed class InvoiceResult<T> {
  const InvoiceResult();
}

class InvoiceSuccess<T> extends InvoiceResult<T> {
  const InvoiceSuccess(this.value);
  final T value;
}

class InvoiceError<T> extends InvoiceResult<T> {
  const InvoiceError(this.failure, this.message);
  final InvoiceFailure failure;
  final String message;
}

class IssuedInvoice {
  const IssuedInvoice(this.id, this.number);
  final String id, number;
}

/// Parses decimals without floating point rounding (money: 2, quantity: 3).
int? parseInvoiceDecimal(String input, int decimals) {
  final value = input.trim();
  if (!RegExp('^\\d+(?:\\.\\d{1,$decimals})?\$').hasMatch(value)) return null;
  final parts = value.split('.');
  final whole = int.tryParse(parts[0]);
  if (whole == null || whole > 1000000000) return null;
  final scale = decimals == 2 ? 100 : 1000;
  return whole * scale +
      int.parse((parts.length == 2 ? parts[1] : '').padRight(decimals, '0'));
}

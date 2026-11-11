import 'dart:convert';
import 'dart:typed_data';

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
  static const maxMilestones = 10;
  static const workCategories = [
    'Main Gate',
    'Windows',
    'Safety Grills',
    'Railings',
    'Glass Work',
    'Shower Cabin',
    'Staircase',
  ];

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
    this.categories = const [],
    this.quotationAttachment,
    this.bankDetails = invoiceBankDetails,
    this.milestoneDays,
    this.milestonePercentages = const [],
  });
  final String customerName,
      customerPhone,
      customerAddress,
      project,
      quotationReference;
  final String issuerName, issuerContact, invoiceDate, dueDate, notes, terms;
  final List<InvoiceLine> items;
  final List<String> categories;
  final InvoiceQuotation? quotationAttachment;
  final String bankDetails;
  final int? milestoneDays;
  final List<int> milestonePercentages;
  String get workSummary =>
      categories.isEmpty ? project : categories.join(', ');
  final int discountMinor, taxBps;
  int get subtotalMinor => items.fold(0, (sum, line) => sum + line.amountMinor);
  int get taxMinor =>
      ((subtotalMinor - discountMinor) * taxBps + 5000) ~/ 10000;
  int get totalMinor => subtotalMinor - discountMinor + taxMinor;

  List<int> get milestoneAmounts => _milestoneAmounts(milestonePercentages);

  List<int> _milestoneAmounts(Iterable<int> percentages) {
    var cumulativePercent = 0;
    var allocated = 0;
    final amounts = <int>[];
    final total = totalMinor;
    for (final percent in percentages) {
      cumulativePercent += percent;
      final target = (total * cumulativePercent + 50) ~/ 100;
      amounts.add(target - allocated);
      allocated = target;
    }
    return amounts;
  }

  Map<String, dynamic> toMap() => {
    'customerName': customerName,
    'customerPhone': customerPhone,
    'customerAddress': customerAddress,
    'project': project,
    'quotationReference': quotationReference,
    if (quotationAttachment?.bytes case final Uint8List bytes)
      'quotationAttachment': {
        'name': quotationAttachment!.name,
        'base64': base64Encode(bytes),
      },
    'issuerName': issuerName,
    'issuerContact': issuerContact,
    'invoiceDate': invoiceDate,
    'dueDate': dueDate,
    'milestoneDays': ?milestoneDays,
    if (milestoneDays != null) 'milestonePercentages': milestonePercentages,
    'items': items.map((item) => item.toMap()).toList(),
    'discountMinor': discountMinor,
    'taxBps': taxBps,
    'notes': notes,
    'terms': terms,
    if (categories.isNotEmpty) 'categories': categories,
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
    this.customerResponse = '',
    this.milestones = const [],
    this.lastMilestonePaymentDate,
    this.revision = 1,
  });
  final String id, number, status, createdBy, voidReason, createdByName;
  final int sequence, paidMinor, revision;
  final DateTime? createdAt;
  final InvoiceDraft details;
  final String customerResponse;
  final List<InvoiceMilestone> milestones;
  final String? lastMilestonePaymentDate;
  bool get canEdit => status == 'issued' && paidMinor == 0;

  // Older invoices may state their full schedule in the issued terms.
  List<({int percent, String trigger, int amountMinor})> get termMilestones {
    if (milestones.isNotEmpty) return const [];
    final clauses = details.terms
        .split(RegExp(r'[;\r\n]+'))
        .map((clause) => clause.trim())
        .where((clause) => clause.isNotEmpty)
        .toList();
    if (clauses.length < 2 || clauses.length > InvoiceDraft.maxMilestones) {
      return const [];
    }
    final pattern = RegExp(
      r'^([1-9]\d?)\s*%\s+((?:advance|after|on|upon|at|before)\b.*)$',
      caseSensitive: false,
    );
    final terms = <({int percent, String trigger})>[];
    for (final clause in clauses) {
      final match = pattern.firstMatch(clause);
      if (match == null || match[2]!.contains('%')) return const [];
      terms.add((percent: int.parse(match[1]!), trigger: match[2]!));
    }
    if (terms.fold(0, (sum, row) => sum + row.percent) != 100) {
      return const [];
    }
    final amounts = details._milestoneAmounts(terms.map((row) => row.percent));
    if (amounts.any((amount) => amount <= 0)) return const [];
    return [
      for (final (index, row) in terms.indexed)
        (
          percent: row.percent,
          trigger: row.trigger,
          amountMinor: amounts[index],
        ),
    ];
  }

  InvoiceMilestone? get nextMilestone =>
      milestones.where((row) => row.balanceMinor > 0).firstOrNull;
  String? get activeDueDate =>
      milestones.isEmpty ? details.dueDate : nextMilestone?.dueDate;
  int get balanceMinor => details.totalMinor - paidMinor;
  String statusOn(DateTime today) {
    if (status == 'void') return 'Cancelled';
    if (status == 'paid') return 'Paid';
    final day =
        '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    if (activeDueDate case final due? when due.compareTo(day) < 0) {
      return 'Overdue';
    }
    return status == 'partial' ? 'Part paid' : 'Unpaid';
  }
}

class InvoiceMilestone {
  const InvoiceMilestone(
    this.percent,
    this.amountMinor,
    this.paidMinor,
    this.dueDate,
  );
  final int percent, amountMinor, paidMinor;
  final String? dueDate;
  int get balanceMinor => amountMinor - paidMinor;
}

class InvoicePaymentReceipt {
  const InvoicePaymentReceipt({
    required this.reference,
    required this.paidToDateMinor,
    required this.balanceMinor,
    required this.allocations,
    this.nextDueDate,
    this.nextAmountMinor,
  });
  final String reference;
  final int paidToDateMinor, balanceMinor;
  final List<({int? milestoneNumber, int percent, int amountMinor})>
  allocations;
  final String? nextDueDate;
  final int? nextAmountMinor;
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
    this.receipt,
  });
  final String type, actorUid, actorName, paymentDate, method, reference, note;
  final DateTime? createdAt;
  final int amountMinor;
  final InvoicePaymentReceipt? receipt;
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

const invoiceIssuer = 'Get Estimates';
const invoiceBankDetails =
    'United Bank Limited\n'
    'Account title: GET ESTIMATES SMC PVT LTD\n'
    'Account number: 388646632\n'
    'Branch code: 1192';

class InvoiceQuotation {
  const InvoiceQuotation(this.name, this.size, {this.bytes});

  static const maxMegabytes = 3;
  static const maxBytes = maxMegabytes * 1024 * 1024;
  final String name;
  final int size;
  final Uint8List? bytes;
}

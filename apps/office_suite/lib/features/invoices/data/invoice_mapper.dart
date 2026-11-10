import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/invoice.dart';

OfficeInvoice invoiceFromMap(String id, Map<String, dynamic> data) {
  String str(String key) => data[key] as String? ?? '';
  int number(String key) => (data[key] as num?)?.toInt() ?? 0;
  final attachment = data['quotationAttachment'];
  final plan = data['paymentPlan'] as Map?;
  return OfficeInvoice(
    id: id,
    number: str('number'),
    sequence: number('sequence'),
    revision: (data['revision'] as num?)?.toInt() ?? 1,
    status: str('status'),
    paidMinor: number('paidMinor'),
    createdBy: str('createdBy'),
    createdByName: data['createdByName'] as String? ?? 'Office staff',
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    voidReason: str('voidReason'),
    customerResponse: str('customerResponse'),
    milestones: [
      for (final row in (plan?['installments'] as List? ?? const []))
        InvoiceMilestone(
          (row['percent'] as num).toInt(),
          (row['amountMinor'] as num).toInt(),
          (row['paidMinor'] as num).toInt(),
          row['dueDate'] as String?,
        ),
    ],
    lastMilestonePaymentDate: plan?['lastPaymentDate'] as String?,
    details: InvoiceDraft(
      customerName: str('customerName'),
      customerPhone: str('customerPhone'),
      customerAddress: str('customerAddress'),
      project: str('project'),
      quotationReference: str('quotationReference'),
      quotationAttachment: switch (attachment) {
        {'name': final String name, 'size': final num size} => InvoiceQuotation(
          name,
          size.toInt(),
        ),
        _ => null,
      },
      issuerName: str('issuerName'),
      issuerContact: str('issuerContact'),
      bankDetails: data['bankDetails'] as String? ?? invoiceBankDetails,
      invoiceDate: str('invoiceDate'),
      dueDate: str('dueDate'),
      milestoneDays: (plan?['daysAfterPayment'] as num?)?.toInt(),
      items: (data['items'] as List)
          .map((raw) {
            final row = Map<String, dynamic>.from(raw as Map);
            return InvoiceLine(
              description: row['description'] as String,
              unit: row['unit'] as String,
              quantityMilli: (row['quantityMilli'] as num).toInt(),
              rateMinor: (row['rateMinor'] as num).toInt(),
            );
          })
          .toList(growable: false),
      discountMinor: number('discountMinor'),
      taxBps: number('taxBps'),
      notes: str('notes'),
      terms: str('terms'),
      categories:
          (data['categories'] as List?)?.whereType<String>().toList(
            growable: false,
          ) ??
          const [],
    ),
  );
}

InvoiceEvent invoiceEventFromMap(Map<String, dynamic> data) {
  final receipt = data['receipt'] as Map?;
  return InvoiceEvent(
    type: data['type'] as String,
    actorUid: data['actorUid'] as String,
    actorName: data['actorName'] as String? ?? 'Office staff',
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    amountMinor: (data['amountMinor'] as num?)?.toInt() ?? 0,
    paymentDate: data['paymentDate'] as String? ?? '',
    method: data['method'] as String? ?? '',
    reference: data['reference'] as String? ?? '',
    note: (data['note'] ?? data['reason'] ?? '') as String,
    receipt: receipt == null
        ? null
        : InvoicePaymentReceipt(
            reference: receipt['reference'] as String,
            paidToDateMinor: (receipt['paidToDateMinor'] as num).toInt(),
            balanceMinor: (receipt['balanceMinor'] as num).toInt(),
            nextDueDate: receipt['nextDueDate'] as String?,
            nextAmountMinor: (receipt['nextAmountMinor'] as num?)?.toInt(),
            allocations: [
              for (final row in receipt['allocations'] as List)
                (
                  milestoneNumber: (row['milestoneNumber'] as num?)?.toInt(),
                  percent: (row['percent'] as num).toInt(),
                  amountMinor: (row['amountMinor'] as num).toInt(),
                ),
            ],
          ),
  );
}

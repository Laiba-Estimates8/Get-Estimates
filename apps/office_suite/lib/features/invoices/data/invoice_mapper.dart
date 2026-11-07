import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/invoice.dart';

OfficeInvoice invoiceFromMap(String id, Map<String, dynamic> data) {
  String str(String key) => data[key] as String? ?? '';
  int number(String key) => (data[key] as num?)?.toInt() ?? 0;
  return OfficeInvoice(
    id: id,
    number: str('number'),
    sequence: number('sequence'),
    status: str('status'),
    paidMinor: number('paidMinor'),
    createdBy: str('createdBy'),
    createdByName: data['createdByName'] as String? ?? 'Office staff',
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    voidReason: str('voidReason'),
    details: InvoiceDraft(
      customerName: str('customerName'),
      customerPhone: str('customerPhone'),
      customerAddress: str('customerAddress'),
      project: str('project'),
      quotationReference: str('quotationReference'),
      issuerName: str('issuerName'),
      issuerContact: str('issuerContact'),
      invoiceDate: str('invoiceDate'),
      dueDate: str('dueDate'),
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
    ),
  );
}

InvoiceEvent invoiceEventFromMap(Map<String, dynamic> data) => InvoiceEvent(
  type: data['type'] as String,
  actorUid: data['actorUid'] as String,
  actorName: data['actorName'] as String? ?? 'Office staff',
  createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
  amountMinor: (data['amountMinor'] as num?)?.toInt() ?? 0,
  paymentDate: data['paymentDate'] as String? ?? '',
  method: data['method'] as String? ?? '',
  reference: data['reference'] as String? ?? '',
  note: (data['note'] ?? data['reason'] ?? '') as String,
);

import 'package:cloud_firestore/cloud_firestore.dart';

// ─── Category constants ───────────────────────────────────────────────────────

abstract class FinanceTxType {
  static const incoming = 'incoming';
  static const outgoing = 'outgoing';
}

abstract class FinancePaymentStatus {
  static const due = 'Due';
  static const paid = 'Paid';
}

abstract class FinanceCategory {
  // Incoming
  static const projectShare    = 'Project Share';
  static const vettingService  = 'Vetting Service';
  static const subscription    = 'Subscription';

  // Outgoing
  static const salaries        = 'Salaries';
  static const salesCommission = 'Sales Commission';
  static const transport       = 'Transport';
  static const accessories     = 'Accessories';
  static const maintenance     = 'Maintenance';
  static const vehicle         = 'Vehicle';
  static const rent            = 'Rent';
  static const equipment       = 'Equipment';
  static const miscellaneous   = 'Miscellaneous';

  static const allIncoming = [projectShare, vettingService, subscription];
  static const allOutgoing = [
    salaries, salesCommission, transport, accessories,
    maintenance, vehicle, rent, equipment, miscellaneous,
  ];

  /// Roles that are eligible to receive sales commission.
  static bool isCommissionRole(String role) {
    final r = role.toLowerCase();
    return r == 'salesmanager' || r == 'fse' || r == 'mag' || r == 'magmanager';
  }
}

// ─── Model ───────────────────────────────────────────────────────────────────

class FinanceTransactionModel {
  const FinanceTransactionModel({
    required this.id,
    required this.transactionId,
    required this.type,
    required this.category,
    required this.concernName,
    required this.amount,
    this.remarks = '',
    required this.createdAt,
    this.createdBy = '',
    this.createdByName = '',
    this.paymentStatus = FinancePaymentStatus.paid,
    this.paidAt,
  });

  final String id;
  final String transactionId; // e.g. TXN-20260225-0042
  final String type;          // 'incoming' | 'outgoing'
  final String category;
  final String concernName;
  final double amount;
  final String remarks;
  final DateTime createdAt;
  final String createdBy;
  final String createdByName;
  final String paymentStatus;
  final DateTime? paidAt;

  bool get isIncoming => type == FinanceTxType.incoming;

  factory FinanceTransactionModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return FinanceTransactionModel(
      id:            doc.id,
      transactionId: d['transactionId'] as String? ?? '',
      type:          d['type']          as String? ?? FinanceTxType.incoming,
      category:      d['category']      as String? ?? '',
      concernName:   d['concernName']   as String? ?? '',
      amount:        (d['amount']  as num?)?.toDouble() ?? 0,
      remarks:       d['remarks']  as String? ?? '',
      createdAt:     (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy:     d['createdBy']     as String? ?? '',
      createdByName: d['createdByName'] as String? ?? '',
      paymentStatus: d['paymentStatus'] as String? ?? FinancePaymentStatus.paid,
      paidAt:        (d['paidAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'transactionId': transactionId,
    'type':          type,
    'category':      category,
    'concernName':   concernName,
    'amount':        amount,
    'remarks':       remarks,
    'createdAt':     FieldValue.serverTimestamp(),
    'createdBy':     createdBy,
    'createdByName': createdByName,
    'paymentStatus': paymentStatus,
    'paidAt':        paidAt != null ? Timestamp.fromDate(paidAt!) : null,
  };
}

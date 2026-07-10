import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/finance_transaction_model.dart';

class FinanceService {
  final _col = FirebaseFirestore.instance.collection('finance_transactions');

  // ── Streams ──────────────────────────────────────────────────────────────

  Stream<QuerySnapshot> getAll() =>
      _col.orderBy('createdAt', descending: true).snapshots();

  Stream<QuerySnapshot> getByType(String type) => _col
      .where('type', isEqualTo: type)
      .orderBy('createdAt', descending: true)
      .snapshots();

  Stream<QuerySnapshot> getByMonth(DateTime month) {
    final start = DateTime(month.year, month.month, 1);
    final nextMonthStart = DateTime(month.year, month.month + 1, 1);
    return _col
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(nextMonthStart))
        .snapshots();
  }

  // ── Write ────────────────────────────────────────────────────────────────

  Future<String> addTransaction({
    required String type,
    required String category,
    required String concernName,
    required double amount,
    String remarks = '',
    String createdBy = '',
    String createdByName = '',
    String paymentStatus = FinancePaymentStatus.paid,
  }) async {
    final txnId = _generateId();
    final ref = _col.doc();
    await ref.set(
      FinanceTransactionModel(
        id: ref.id,
        transactionId: txnId,
        type: type,
        category: category,
        concernName: concernName,
        amount: amount,
        remarks: remarks,
        createdAt: DateTime.now(),
        createdBy: createdBy,
        createdByName: createdByName,
        paymentStatus: paymentStatus,
        paidAt: paymentStatus == FinancePaymentStatus.paid
            ? DateTime.now()
            : null,
      ).toFirestore(),
    );
    return ref.id;
  }

  Future<void> updateTransaction(String id, Map<String, dynamic> data) =>
      _col.doc(id).update(data);

  Future<void> deleteTransaction(String id) => _col.doc(id).delete();

  // ── Helpers ──────────────────────────────────────────────────────────────

  String _generateId() {
    final now = DateTime.now();
    final date =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final rand = (1000 + Random().nextInt(9000)).toString();
    return 'TXN-$date-$rand';
  }
}

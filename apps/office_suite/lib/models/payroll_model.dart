import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/utils/fbr_salary_tax.dart';

class PayrollModel {
  final String id;
  final String userId;
  final String month; // e.g. "2025-02"
  final double baseSalary;
  final double deductions;
  final double netSalary;
  final DateTime createdAt;

  PayrollModel({
    required this.id,
    required this.userId,
    required this.month,
    required this.baseSalary,
    required this.deductions,
    required this.netSalary,
    required this.createdAt,
  });

  factory PayrollModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final salary = (data['salary'] as num?)?.toDouble();
    final baseSalary = (data['baseSalary'] as num?)?.toDouble();
    final commission = (data['commission'] as num?)?.toDouble() ?? 0;
    final lateFee = (data['lateFee'] as num?)?.toDouble();
    final breakFine = (data['breakFine'] as num?)?.toDouble();
    final leaveFine = (data['leaveFine'] as num?)?.toDouble();
    final absentDeduction = (data['absentDeduction'] as num?)?.toDouble();
    final tamperedDataFine = (data['tamperedDataFine'] as num?)?.toDouble();
    final deductionsRaw = (data['deductions'] as num?)?.toDouble();
    final totalDeductionsRaw = (data['totalDeductions'] as num?)?.toDouble();
    final resolvedBase = salary ?? baseSalary ?? 0;
    final incomeTax = monthlySalariedIncomeTax(resolvedBase + commission);
    final resolvedDeductions =
        deductionsRaw ??
        totalDeductionsRaw ??
        (lateFee ?? 0) +
            (breakFine ?? 0) +
            (leaveFine ?? 0) +
            (absentDeduction ?? 0) +
            (tamperedDataFine ?? 0) +
            incomeTax;
    final resolvedNet =
        (data['netSalary'] as num?)?.toDouble() ??
        (resolvedBase + commission - resolvedDeductions);
    return PayrollModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      month: data['month'] ?? '',
      baseSalary: resolvedBase,
      deductions: resolvedDeductions,
      netSalary: resolvedNet,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'month': month,
      'baseSalary': baseSalary,
      'deductions': deductions,
      'netSalary': netSalary,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

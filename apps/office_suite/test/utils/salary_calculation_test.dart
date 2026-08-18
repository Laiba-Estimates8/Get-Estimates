import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/utils/salary_calculation.dart';

void main() {
  group('salary calculation', () {
    test('daily salary rate excludes Sundays from the month divisor', () {
      // July 2026 has 31 days and 4 Sundays, so 27 payable non-Sunday days.
      final rate = dailySalaryRate(
        monthlySalary: 45000,
        month: DateTime(2026, 7),
      );

      expect(rate, closeTo(45000 / 27, 0.001));
    });

    test('absent deduction uses non-Sunday daily wage times absent days', () {
      final deduction = resolvedAbsentDeduction(
        log: const <String, dynamic>{},
        monthlySalary: 45000,
        absentCount: 6,
        month: DateTime(2026, 7),
        parseNum: (value) => value is num ? value.toDouble() : 0,
      );

      expect(deduction, closeTo(10000, 0.001));
    });

    test(
      'saved absent deduction overrides the calculated attendance value',
      () {
        final deduction = resolvedAbsentDeduction(
          log: const <String, dynamic>{'absentDeduction': 2750},
          monthlySalary: 45000,
          absentCount: 6,
          month: DateTime(2026, 7),
          parseNum: (value) => value is num ? value.toDouble() : 0,
          hasSavedOverride: true,
        );

        expect(deduction, 2750);
      },
    );

    test('shared payroll amounts include every saved deduction in net pay', () {
      final payroll = resolvePayrollAmounts(
        user: const <String, dynamic>{'baseSalary': 50000},
        log: const <String, dynamic>{
          'salary': 50000,
          'commission': 5000,
          'breakFine': 700,
          'leaveFine': 900,
          'absentDeduction': 2500,
          'absentDeductionManualOverride': true,
          'tamperedDataFine': 5000,
        },
        month: DateTime(2026, 8),
        lateCount: 2,
        absentCount: 1,
        recordedBreakFine: 300,
        parseNum: (value) => value is num ? value.toDouble() : 0,
      );

      expect(payroll.lateFine, 900);
      expect(payroll.incomeTax, 50);
      expect(payroll.totalDeductions, 10050);
      expect(payroll.netPay, 44950);
    });

    test(
      'joined employee divisor starts from join date and excludes Sundays',
      () {
        // From 10 Jul 2026 to 31 Jul 2026 there are 19 non-Sunday days.
        final rate = dailySalaryRate(
          monthlySalary: 38000,
          month: DateTime(2026, 7),
          joined: DateTime(2026, 7, 10),
        );

        expect(rate, closeTo(38000 / 19, 0.001));
      },
    );
  });
}

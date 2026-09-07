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
        user: const <String, dynamic>{'baseSalary': 50000, 'role': 'mag'},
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

    for (final savedLateFee in [0, 450, 1350]) {
      test(
        'saved late fine $savedLateFee is used even when attendance differs',
        () {
          final payroll = resolvePayrollAmounts(
            user: const {'baseSalary': 50000, 'role': 'hr'},
            log: {'lateFee': savedLateFee},
            month: DateTime(2026, 8),
            lateCount: 2,
            absentCount: 0,
            recordedBreakFine: 0,
            parseNum: (value) => value is num ? value.toDouble() : 0,
          );

          expect(payroll.lateFine, savedLateFee);
          expect(payroll.netPay, 50000 - savedLateFee);
        },
      );
    }

    for (final role in [
      'mag',
      'magmanager',
      'salesmanager',
      'fse',
      'hr',
      'qc',
    ]) {
      test('commission and tax follow salary log eligibility for $role', () {
        final eligible = [
          'mag',
          'magmanager',
          'salesmanager',
          'fse',
        ].contains(role);
        final payroll = resolvePayrollAmounts(
          user: {'baseSalary': 50000, 'role': role},
          log: const {'commission': 5000},
          month: DateTime(2026, 8),
          lateCount: 0,
          absentCount: 0,
          recordedBreakFine: 0,
          parseNum: (value) => value is num ? value.toDouble() : 0,
        );

        expect(payroll.commission, eligible ? 5000 : 0);
        expect(payroll.incomeTax, eligible ? 50 : 0);
        expect(payroll.netPay, eligible ? 54950 : 50000);
      });
    }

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

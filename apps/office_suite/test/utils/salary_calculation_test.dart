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

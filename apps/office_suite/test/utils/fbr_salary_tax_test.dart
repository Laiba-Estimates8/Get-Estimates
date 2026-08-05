import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/utils/fbr_salary_tax.dart';

void main() {
  group('FBR monthly salaried income tax FY 2026-27', () {
    test('is zero through PKR 50,000', () {
      expect(monthlySalariedIncomeTax(50000), 0);
    });

    test('applies one percent above PKR 50,000', () {
      expect(monthlySalariedIncomeTax(75000), 250);
    });

    test('includes the fixed monthly amount in progressive slabs', () {
      expect(monthlySalariedIncomeTax(150000), 6000);
      expect(monthlySalariedIncomeTax(200000), closeTo(13000, .01));
    });

    test('applies the highest slab above PKR 583,333.33', () {
      expect(monthlySalariedIncomeTax(600000), closeTo(124500, .01));
    });
  });
}

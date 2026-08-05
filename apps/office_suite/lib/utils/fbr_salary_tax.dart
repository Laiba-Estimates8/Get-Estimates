class FbrMonthlySalaryTaxSlab {
  const FbrMonthlySalaryTaxSlab({
    required this.lowerExclusive,
    this.upperInclusive,
    required this.rate,
    required this.fixedTax,
  });

  final double lowerExclusive;
  final double? upperInclusive;
  final double rate;
  final double fixedTax;

  double taxFor(double monthlyTaxableSalary) {
    if (monthlyTaxableSalary <= lowerExclusive) return 0;
    return fixedTax + (monthlyTaxableSalary - lowerExclusive) * rate;
  }
}

/// Pakistan FBR salaried-individual slabs for Tax Year 2027 / FY 2026-27.
/// Annual thresholds and fixed amounts from Finance Act 2026 are divided by 12.
const fbrMonthlySalaryTaxSlabs = <FbrMonthlySalaryTaxSlab>[
  FbrMonthlySalaryTaxSlab(
    lowerExclusive: 0,
    upperInclusive: 50000,
    rate: 0,
    fixedTax: 0,
  ),
  FbrMonthlySalaryTaxSlab(
    lowerExclusive: 50000,
    upperInclusive: 100000,
    rate: .01,
    fixedTax: 0,
  ),
  FbrMonthlySalaryTaxSlab(
    lowerExclusive: 100000,
    upperInclusive: 2200000 / 12,
    rate: .11,
    fixedTax: 6000 / 12,
  ),
  FbrMonthlySalaryTaxSlab(
    lowerExclusive: 2200000 / 12,
    upperInclusive: 3200000 / 12,
    rate: .20,
    fixedTax: 116000 / 12,
  ),
  FbrMonthlySalaryTaxSlab(
    lowerExclusive: 3200000 / 12,
    upperInclusive: 4100000 / 12,
    rate: .25,
    fixedTax: 316000 / 12,
  ),
  FbrMonthlySalaryTaxSlab(
    lowerExclusive: 4100000 / 12,
    upperInclusive: 5600000 / 12,
    rate: .29,
    fixedTax: 541000 / 12,
  ),
  FbrMonthlySalaryTaxSlab(
    lowerExclusive: 5600000 / 12,
    upperInclusive: 7000000 / 12,
    rate: .32,
    fixedTax: 976000 / 12,
  ),
  FbrMonthlySalaryTaxSlab(
    lowerExclusive: 7000000 / 12,
    rate: .35,
    fixedTax: 1424000 / 12,
  ),
];

double monthlySalariedIncomeTax(double monthlyTaxableSalary) {
  if (monthlyTaxableSalary <= 0) return 0;
  for (final slab in fbrMonthlySalaryTaxSlabs) {
    final upper = slab.upperInclusive;
    if (upper == null || monthlyTaxableSalary <= upper) {
      return slab.taxFor(monthlyTaxableSalary);
    }
  }
  return 0;
}

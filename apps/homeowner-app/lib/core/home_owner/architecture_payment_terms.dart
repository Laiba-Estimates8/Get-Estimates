/// Architecture checkout is split into two payment milestones (50% / 50%).
enum ArchitecturePaymentTerm {
  term1(
    1,
    'Term 1',
    50,
    '50% advance, once you selected your design',
  ),
  term2(
    2,
    'Term 2',
    50,
    '50% remaining, Once you have confirmed all changes.',
  );

  const ArchitecturePaymentTerm(
    this.termIndex,
    this.label,
    this.percent,
    this.description,
  );

  final int termIndex;
  final String label;
  final int percent;
  final String description;

  static ArchitecturePaymentTerm? fromIndex(int? value) {
    return switch (value) {
      1 => ArchitecturePaymentTerm.term1,
      2 => ArchitecturePaymentTerm.term2,
      _ => null,
    };
  }
}

/// Splits [architectureSubtotalPkr] into two integer PKR amounts (50/50).
/// Remainder from rounding is applied to Term 1 so the parts sum exactly.
List<int> architecturePaymentTermAmounts(int architectureSubtotalPkr) {
  if (architectureSubtotalPkr <= 0) {
    return const [0, 0];
  }
  final term1 = (architectureSubtotalPkr * 50 / 100).round();
  final term2 = architectureSubtotalPkr - term1;
  return [term1, term2];
}

int architecturePaymentTermAmount(
  int architectureSubtotalPkr,
  ArchitecturePaymentTerm term,
) {
  final amounts = architecturePaymentTermAmounts(architectureSubtotalPkr);
  return amounts[term.termIndex - 1];
}

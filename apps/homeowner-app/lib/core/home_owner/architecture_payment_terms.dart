/// Architecture checkout is split into three payment milestones.
enum ArchitecturePaymentTerm {
  term1(1, 'Term 1', 40),
  term2(2, 'Term 2', 30),
  term3(3, 'Term 3', 30);

  const ArchitecturePaymentTerm(this.termIndex, this.label, this.percent);

  final int termIndex;
  final String label;
  final int percent;

  static ArchitecturePaymentTerm? fromIndex(int? value) {
    return switch (value) {
      1 => ArchitecturePaymentTerm.term1,
      2 => ArchitecturePaymentTerm.term2,
      3 => ArchitecturePaymentTerm.term3,
      _ => null,
    };
  }
}

/// Splits [architectureSubtotalPkr] into three integer PKR amounts (40/30/30).
/// Remainder from rounding is applied to Term 1 so the parts sum exactly.
List<int> architecturePaymentTermAmounts(int architectureSubtotalPkr) {
  if (architectureSubtotalPkr <= 0) {
    return const [0, 0, 0];
  }
  final term1 = (architectureSubtotalPkr * 40 / 100).round();
  final term2 = (architectureSubtotalPkr * 30 / 100).round();
  final term3 = architectureSubtotalPkr - term1 - term2;
  return [term1, term2, term3];
}

int architecturePaymentTermAmount(
  int architectureSubtotalPkr,
  ArchitecturePaymentTerm term,
) {
  final amounts = architecturePaymentTermAmounts(architectureSubtotalPkr);
  return amounts[term.termIndex - 1];
}

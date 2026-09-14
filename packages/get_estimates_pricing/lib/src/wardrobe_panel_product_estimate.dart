class WardrobePanelProductEstimate {
  const WardrobePanelProductEstimate._();

  static double areaSqFt({required double widthFt, required double heightFt}) {
    if (!widthFt.isFinite || !heightFt.isFinite) return 0;
    final safeWidth = widthFt < 0 ? 0.0 : widthFt;
    final safeHeight = heightFt < 0 ? 0.0 : heightFt;
    return safeWidth * safeHeight;
  }

  static double totalPkr({
    required double widthFt,
    required double heightFt,
    required double pricePerSqft,
  }) {
    if (!pricePerSqft.isFinite || pricePerSqft <= 0) return 0;
    return areaSqFt(widthFt: widthFt, heightFt: heightFt) * pricePerSqft;
  }
}

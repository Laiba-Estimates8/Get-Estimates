class FeetInchesValue {
  const FeetInchesValue({required this.feet, required this.inches});

  final int feet;
  final int inches;
}

class FeetInchesConverter {
  FeetInchesConverter._();

  static double parseFeet(String raw) {
    final normalized = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(normalized) ?? 0;
  }

  static FeetInchesValue splitFromFeetText(String raw) {
    final totalFeet = parseFeet(raw);
    var feet = totalFeet.floor().clamp(0, 1000000);
    var inches = ((totalFeet - feet) * 12).round();
    if (inches >= 12) {
      feet += inches ~/ 12;
      inches = inches % 12;
    }
    return FeetInchesValue(feet: feet, inches: inches.clamp(0, 11));
  }

  static String formatFeetText({
    required String feetText,
    required String inchesText,
  }) {
    final feet = int.tryParse(feetText.trim()) ?? 0;
    var inches = int.tryParse(inchesText.trim()) ?? 0;
    if (inches < 0) inches = 0;
    if (inches > 11) inches = 11;
    final totalFeet = feet + (inches / 12);
    if (totalFeet <= 0) return '0ft';
    final fixed = totalFeet.toStringAsFixed(2);
    final normalized = fixed.replaceFirst(RegExp(r'(\.\d*?)0+$'), r'$1');
    final compact = normalized.replaceFirst(RegExp(r'\.$'), '');
    return '${compact}ft';
  }
}

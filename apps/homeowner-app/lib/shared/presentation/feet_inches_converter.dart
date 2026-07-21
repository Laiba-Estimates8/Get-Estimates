class FeetInchesValue {
  const FeetInchesValue({required this.feet, required this.inches});

  final int feet;
  final int inches;
}

class FeetInchesConverter {
  FeetInchesConverter._();

  static double parseFeet(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized.isEmpty) return 0;

    final feetAndInches = RegExp(
      r'''^(\d+(?:\.\d+)?)\s*(?:ft|feet|foot|')\s*(\d+(?:\.\d+)?)?\s*(?:in|inches|inch|")?''',
    ).firstMatch(normalized);
    if (feetAndInches != null) {
      final feet = double.tryParse(feetAndInches.group(1)!) ?? 0;
      final inches = double.tryParse(feetAndInches.group(2) ?? '') ?? 0;
      return feet + (inches.clamp(0, 11) / 12);
    }

    final numeric = RegExp(r'\d+(?:\.\d+)?').firstMatch(normalized)?.group(0);
    return double.tryParse(numeric ?? '') ?? 0;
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

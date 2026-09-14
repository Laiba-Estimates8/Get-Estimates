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

    final inchesOnly = RegExp(
      r'''^(\d+(?:\.\d+)?)\s*(?:in|inches|inch|")$''',
    ).firstMatch(normalized);
    if (inchesOnly != null) {
      final inches = double.tryParse(inchesOnly.group(1)!) ?? 0;
      return inches / 12;
    }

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

  /// Converts a window dimension into the homeowner app's canonical decimal
  /// feet display. Explicit inch values are converted directly; bare
  /// residential window dimensions above 30 are treated as legacy inch values
  /// from working drawings (for example, 126 -> 10.5ft).
  static String normalizeWindowDimension(String raw) {
    final value = raw.trim().toLowerCase();
    if (value.isEmpty) return '';

    final explicitFeet =
        value.contains('ft') ||
        value.contains('feet') ||
        value.contains('foot') ||
        value.contains("'");
    final explicitInches = value.contains('in') || value.contains('"');
    final numeric = double.tryParse(
      RegExp(r'^\s*(\d+(?:\.\d+)?)').firstMatch(value)?.group(1) ?? '',
    );

    if (!explicitFeet && numeric != null && !explicitInches && numeric > 30) {
      return _formatTotalFeet(numeric / 12);
    }

    return _formatTotalFeet(parseFeet(value));
  }

  static String _formatTotalFeet(double totalFeet) {
    if (totalFeet <= 0) return '0ft';
    final fixed = totalFeet.toStringAsFixed(2);
    final compact = fixed
        .replaceFirst(RegExp(r'(\.\d*?)0+$'), r'$1')
        .replaceFirst(RegExp(r'\.$'), '');
    return '${compact}ft';
  }
}

import 'package:flutter/services.dart';

/// Keeps a trailing `ft` unit and places the cursor before it.
/// Typing replaces the numeric portion without requiring deleting the unit.
class FeetTextInputFormatter extends TextInputFormatter {
  const FeetTextInputFormatter();

  static const String unit = 'ft';

  String _normalize(String raw) {
    final lower = raw.toLowerCase();
    final withoutUnit = lower.replaceAll(unit, '');
    final digitsOnly = withoutUnit.replaceAll(RegExp(r'[^0-9.]'), '');

    if (digitsOnly.isEmpty) return '0$unit';

    // Keep only the first decimal point.
    final parts = digitsOnly.split('.');
    final normalized = parts.length <= 1
        ? parts.first
        : '${parts.first}.${parts.sublist(1).join()}';

    // Strip leading zeros so typing over `0ft` becomes `5ft` (keep "0.x").
    final cleaned = normalized.startsWith('0') && !normalized.startsWith('0.')
        ? normalized.replaceFirst(RegExp(r'^0+'), '')
        : normalized;
    final cleanedNonEmpty = cleaned.isEmpty ? '0' : cleaned;

    return '$cleanedNonEmpty$unit';
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final nextText = _normalize(newValue.text);
    final caret = nextText.length - unit.length;

    return TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(
        offset: caret.clamp(0, nextText.length),
      ),
    );
  }
}

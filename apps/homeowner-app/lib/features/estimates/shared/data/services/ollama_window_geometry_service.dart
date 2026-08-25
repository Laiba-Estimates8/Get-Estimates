import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Uses a local Ollama vision model to identify the construction geometry of a
/// selected inspiration image. The PDF renderer consumes this structured data
/// and draws the elevation itself, so the AI cannot stretch or invent a sketch.
final class OllamaWindowGeometryService {
  OllamaWindowGeometryService._();

  static const _model = String.fromEnvironment(
    'OLLAMA_MODEL',
    defaultValue: 'qwen2.5vl:7b',
  );
  static const _endpoint = String.fromEnvironment(
    'OLLAMA_URL',
    defaultValue: 'http://127.0.0.1:11434',
  );

  static Future<Map<String, dynamic>?> analyze(Uint8List imageBytes) async {
    if (imageBytes.isEmpty) return null;
    try {
      final response = await http
          .post(
            Uri.parse('$_endpoint/api/generate'),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({
              'model': _model,
              'stream': false,
              'format': 'json',
              'images': [base64Encode(imageBytes)],
              'prompt':
                  '''Analyze this window or door product image for a technical front elevation.
Return JSON only with these fields:
shape: one of rectangle, arched, round
openingType: one of fixed, sliding, double_hung, casement, awning, unknown
panels: integer 1 through 8
verticalDivisions: integer 0 through 6
horizontalDivisions: integer 0 through 6
hasSidelights: boolean
hasGeorgianGrid: boolean
confidence: number from 0 to 1
notes: short description
Count visible structural panels, rails, mullions, and grid bars. Do not infer dimensions from pixels.''',
            }),
          )
          // Keep PDF generation responsive when the phone is not connected to
          // the developer machine or Ollama is still starting.
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final envelope = jsonDecode(response.body);
      final raw = envelope is Map ? envelope['response'] : null;
      if (raw is! String || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final result = <String, dynamic>{...decoded};
      final confidence = _number(result['confidence']);
      if (confidence < 0.45) return null;
      result['panels'] = _int(result['panels'], min: 1, max: 8, fallback: 1);
      result['verticalDivisions'] = _int(
        result['verticalDivisions'],
        min: 0,
        max: 6,
        fallback: 0,
      );
      result['horizontalDivisions'] = _int(
        result['horizontalDivisions'],
        min: 0,
        max: 6,
        fallback: 0,
      );
      result['hasSidelights'] = result['hasSidelights'] == true;
      result['hasGeorgianGrid'] = result['hasGeorgianGrid'] == true;
      result['confidence'] = confidence;
      return result;
    } catch (_) {
      // Ollama is an optional local enhancement. Metadata drawing remains the
      // reliable fallback when the service is unavailable or times out.
      return null;
    }
  }

  static double _number(Object? value) {
    if (value is num) return value.toDouble().clamp(0, 1);
    return double.tryParse('$value')?.clamp(0, 1) ?? 0;
  }

  static int _int(
    Object? value, {
    required int min,
    required int max,
    required int fallback,
  }) {
    final parsed = value is num ? value.toInt() : int.tryParse('$value');
    return (parsed ?? fallback).clamp(min, max);
  }
}

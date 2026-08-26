import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Optional local vision fallback for locating and classifying a selected
/// inspiration design before the deterministic source-image trace is created.
final class OllamaWindowGeometryService {
  OllamaWindowGeometryService._();

  static const _model = String.fromEnvironment(
    'OLLAMA_MODEL',
    defaultValue: 'qwen2.5vl:7b',
  );
  static const _endpoint = String.fromEnvironment(
    'OLLAMA_URL',
    defaultValue: '',
  );

  static Future<Map<String, dynamic>?> analyze(
    Uint8List imageBytes, {
    String category = '',
    String title = '',
  }) async {
    if (imageBytes.isEmpty || _endpoint.trim().isEmpty) return null;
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
                  '''Analyze the selected architectural or interior product for a technical front elevation.
Category: ${category.trim().isEmpty ? 'unknown' : category.trim()}
Title: ${title.trim().isEmpty ? 'unknown' : title.trim()}
Return JSON only with these fields:
shape: one of rectangle, arched, round
openingType: one of fixed, sliding, double_hung, casement, awning, unknown
panels: integer 1 through 8
verticalDivisions: integer 0 through 6
horizontalDivisions: integer 0 through 6
hasSidelights: boolean
hasGeorgianGrid: boolean
productBounds: object with left, top, right, bottom as numbers from 0 to 1 around only the selected product
confidence: number from 0 to 1
notes: short description
Locate the complete selected product and count only visible structural panels, rails, mullions, and grid bars. Exclude walls, plants, furniture, sky, and floor. Do not infer physical dimensions from pixels.''',
            }),
          )
          // Keep PDF generation responsive when the phone is not connected to
          // the developer machine or Ollama is still starting.
          .timeout(const Duration(seconds: 18));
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
      result['analysisSource'] = 'ollama';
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

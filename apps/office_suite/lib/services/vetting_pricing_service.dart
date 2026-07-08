import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';

class VettingPricingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _col = 'system_settings';
  static const _doc = 'vetting_charges';

  static const Map<String, double> defaultCharges = {
    'Main Gate': 12000,
    'Window': 4500,
    'Railings & Grills': 3500,
    'Wardrobe & Panels': 6000,
  };

  static const _legacyChargeKey = 'Safety Grill';
  static const _currentChargeKey = 'Railings & Grills';

  /// In-memory merge: prefer [Railings & Grills], drop legacy [Safety Grill].
  static Map<String, double> _withLegacyAliases(Map<String, double> parsed) {
    final m = Map<String, double>.from(parsed);
    if (!m.containsKey(_legacyChargeKey)) return m;
    if (!m.containsKey(_currentChargeKey)) {
      m[_currentChargeKey] = m[_legacyChargeKey]!;
    }
    m.remove(_legacyChargeKey);
    return m;
  }

  /// Writes merged keys to Firestore when the stored map still uses the legacy key.
  Future<void> _persistMigratedChargesIfNeeded(
    Map<String, double> rawParsed,
    Map<String, double> merged,
  ) async {
    if (!rawParsed.containsKey(_legacyChargeKey)) return;
    try {
      await _db.collection(_col).doc(_doc).set({
        'charges': merged.map((k, v) => MapEntry(k, v)),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': 'auto:migrate-safety-grill-to-railings-grills',
      }, SetOptions(merge: true));
    } catch (e, st) {
      OfficeSuiteLogger.warning(
        'firestore_write_error',
        <String, Object?>{
          'feature': 'vetting_pricing',
          'route': '/vetting-charges',
          'operation': 'persist_migrated_charge_keys',
          'traceId': OfficeSuiteLogger.ensureTraceId('vetting-pricing'),
        },
        error: e,
        stackTrace: st,
      );
    }
  }

  Stream<Map<String, double>> streamCharges() {
    return _db.collection(_col).doc(_doc).snapshots().asyncMap((snap) async {
      final data = snap.data() ?? const <String, dynamic>{};
      final raw = data['charges'] as Map<String, dynamic>?;
      if (raw == null || raw.isEmpty) return defaultCharges;
      final parsed = <String, double>{};
      for (final entry in raw.entries) {
        final n = entry.value;
        if (n is num) {
          parsed[entry.key] = n.toDouble();
        }
      }
      if (parsed.isEmpty) return defaultCharges;
      final merged = _withLegacyAliases(parsed);
      await _persistMigratedChargesIfNeeded(parsed, merged);
      return merged;
    });
  }

  Future<Map<String, double>> getCharges() async {
    final snap = await _db.collection(_col).doc(_doc).get();
    final data = snap.data() ?? const <String, dynamic>{};
    final raw = data['charges'] as Map<String, dynamic>?;
    if (raw == null || raw.isEmpty) return defaultCharges;
    final parsed = <String, double>{};
    for (final entry in raw.entries) {
      final n = entry.value;
      if (n is num) {
        parsed[entry.key] = n.toDouble();
      }
    }
    if (parsed.isEmpty) return defaultCharges;
    final merged = _withLegacyAliases(parsed);
    await _persistMigratedChargesIfNeeded(parsed, merged);
    return merged;
  }

  Future<void> saveCharges(
    Map<String, double> charges, {
    String? updatedBy,
  }) async {
    await _db.collection(_col).doc(_doc).set({
      'charges': charges,
      'updatedAt': FieldValue.serverTimestamp(),
      if (updatedBy != null && updatedBy.isNotEmpty) 'updatedBy': updatedBy,
    }, SetOptions(merge: true));
  }
}

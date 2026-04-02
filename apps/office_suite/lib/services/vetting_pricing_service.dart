import 'package:cloud_firestore/cloud_firestore.dart';

class VettingPricingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _col = 'system_settings';
  static const _doc = 'vetting_charges';

  static const Map<String, double> defaultCharges = {
    'Main Gate': 12000,
    'Window': 4500,
    'Safety Grill': 3500,
    'Wardrobe & Panels': 6000,
  };

  Stream<Map<String, double>> streamCharges() {
    return _db.collection(_col).doc(_doc).snapshots().map((snap) {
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
      return parsed.isEmpty ? defaultCharges : parsed;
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
    return parsed.isEmpty ? defaultCharges : parsed;
  }

  Future<void> saveCharges(Map<String, double> charges,
      {String? updatedBy}) async {
    await _db.collection(_col).doc(_doc).set({
      'charges': charges,
      'updatedAt': FieldValue.serverTimestamp(),
      if (updatedBy != null && updatedBy.isNotEmpty) 'updatedBy': updatedBy,
    }, SetOptions(merge: true));
  }
}

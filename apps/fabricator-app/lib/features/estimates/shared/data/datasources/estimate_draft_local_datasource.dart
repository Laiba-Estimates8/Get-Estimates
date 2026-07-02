import 'dart:convert';

import 'package:app/features/estimates/shared/data/models/estimate_draft_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EstimateDraftLocalDataSource {
  static const String _draftsKey = 'fabricator_estimate_drafts_v1';

  Map<String, EstimateDraftModel>? _cache;

  Future<Map<String, EstimateDraftModel>> _loadCache() async {
    if (_cache != null) return _cache!;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_draftsKey);
    if (raw == null || raw.isEmpty) {
      _cache = <String, EstimateDraftModel>{};
      return _cache!;
    }
    final decoded = jsonDecode(raw);
    final next = <String, EstimateDraftModel>{};
    if (decoded is Map<String, dynamic>) {
      for (final entry in decoded.entries) {
        next[entry.key] = EstimateDraftModel.fromJson(
          Map<String, dynamic>.from((entry.value as Map?) ?? const {}),
        );
      }
    }
    _cache = next;
    return next;
  }

  Future<EstimateDraftModel?> loadDraft(String designId) async {
    final cache = await _loadCache();
    return cache[designId];
  }

  Future<void> saveDraft(EstimateDraftModel draft) async {
    final cache = await _loadCache();
    cache[draft.designId] = draft;
    await _persist(cache);
  }

  Future<void> clearDraft(String designId) async {
    final cache = await _loadCache();
    cache.remove(designId);
    await _persist(cache);
  }

  Future<void> _persist(Map<String, EstimateDraftModel> cache) async {
    final preferences = await SharedPreferences.getInstance();
    final payload = <String, dynamic>{
      for (final entry in cache.entries) entry.key: entry.value.toJson(),
    };
    await preferences.setString(_draftsKey, jsonEncode(payload));
  }
}

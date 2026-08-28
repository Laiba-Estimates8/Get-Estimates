import 'package:app/features/auth/data/models/professional_access_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DesignerAccessLocalDataSource {
  static const _legacyCacheKey = 'designer.professionalAccess.v1';
  static const _prefix = 'designer.professionalAccess.v2';
  static const _migrationKey = 'designer.professionalAccess.v2.legacyCleared';

  String _key(String uid) => '$_prefix.$uid';

  Future<ProfessionalAccessModel?> load(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacy(preferences);
    final raw = preferences.getString(_key(uid));
    if (raw == null || raw.isEmpty) return null;
    try {
      return ProfessionalAccessModel.fromJson(raw);
    } catch (_) {
      await preferences.remove(_key(uid));
      return null;
    }
  }

  Future<void> save(ProfessionalAccessModel model) async {
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacy(preferences);
    if (model.uid.trim().isEmpty) return;
    await preferences.setString(_key(model.uid), model.toJson());
  }

  Future<void> clear(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key(uid));
  }

  Future<void> _clearLegacy(SharedPreferences preferences) async {
    if (preferences.getBool(_migrationKey) == true) return;
    await preferences.remove(_legacyCacheKey);
    await preferences.setBool(_migrationKey, true);
  }
}

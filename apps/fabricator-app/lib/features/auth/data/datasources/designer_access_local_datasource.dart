import 'package:app/features/auth/data/models/professional_access_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DesignerAccessLocalDataSource {
  static const _cacheKey = 'designer.professionalAccess.v1';

  Future<ProfessionalAccessModel?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return ProfessionalAccessModel.fromJson(raw);
    } catch (_) {
      await preferences.remove(_cacheKey);
      return null;
    }
  }

  Future<void> save(ProfessionalAccessModel model) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_cacheKey, model.toJson());
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_cacheKey);
  }
}

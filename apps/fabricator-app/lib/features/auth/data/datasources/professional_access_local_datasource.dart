import 'package:app/features/auth/data/models/professional_access_model.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfessionalAccessLocalDataSource {
  static const _prefix = 'professionalAccess.v2';
  static const _legacyDesignerKey = 'designer.professionalAccess.v1';
  static const _migrationKey = 'professionalAccess.v2.legacyCleared';

  String _key(String uid, ProfessionalRole role) =>
      '$_prefix.$uid.${role.backendKey}';

  Future<ProfessionalAccessModel?> load({
    required String uid,
    required ProfessionalRole role,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacy(preferences);
    final raw = preferences.getString(_key(uid, role));
    if (raw == null || raw.isEmpty) return null;
    try {
      final model = ProfessionalAccessModel.fromJson(raw);
      return ProfessionalAccessModel(
        uid: model.uid,
        isAuthenticated: model.isAuthenticated,
        hasDesignerRole: model.hasDesignerRole,
        fullName: model.fullName,
        city: model.city,
        verificationStatus: model.verificationStatus,
        availableRoles: model.availableRoles,
        primaryRole: model.primaryRole,
        source: ProfessionalAccessSource.cache,
      );
    } catch (_) {
      await preferences.remove(_key(uid, role));
      return null;
    }
  }

  Future<void> save({
    required ProfessionalRole role,
    required ProfessionalAccessModel model,
  }) async {
    if (model.uid.trim().isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacy(preferences);
    await preferences.setString(_key(model.uid, role), model.toJson());
  }

  Future<void> clearLegacy() async {
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacy(preferences);
  }

  Future<void> _clearLegacy(SharedPreferences preferences) async {
    if (preferences.getBool(_migrationKey) == true) return;
    await preferences.remove(_legacyDesignerKey);
    await preferences.setBool(_migrationKey, true);
  }
}

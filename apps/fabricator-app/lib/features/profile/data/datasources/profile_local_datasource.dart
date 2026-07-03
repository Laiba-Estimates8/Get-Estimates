import 'package:app/features/profile/data/models/fabricator_profile_local_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileLocalDataSource {
  static const _cachedCurrentProfileKey = 'profile.cachedCurrentProfile';

  Future<FabricatorProfileLocalModel?> loadCurrentProfile() async {
    final preferences = await SharedPreferences.getInstance();
    return FabricatorProfileLocalModel.decode(
      preferences.getString(_cachedCurrentProfileKey),
    );
  }

  Future<void> saveCurrentProfile(FabricatorProfileLocalModel model) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_cachedCurrentProfileKey, model.encode());
  }

  Future<void> clearCurrentProfile() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_cachedCurrentProfileKey);
  }
}

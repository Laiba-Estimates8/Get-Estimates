import 'package:app/features/profile/data/models/fabricator_profile_local_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileLocalDataSource {
  ProfileLocalDataSource({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  static const _legacyKey = 'profile.cachedCurrentProfile';
  static const _prefix = 'profile.v2';
  static const _activeUidKey = 'profile.v2.activeUid';
  static const _migrationKey = 'profile.v2.legacyCleared';

  final FirebaseAuth _auth;

  String get currentUserId => _auth.currentUser?.uid.trim() ?? '';

  String _key(String uid) => '$_prefix.$uid';

  Future<FabricatorProfileLocalModel?> loadCurrentProfile() async {
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacy(preferences);
    final uid = _auth.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) return null;
    await preferences.setString(_activeUidKey, uid);
    return FabricatorProfileLocalModel.decode(preferences.getString(_key(uid)));
  }

  Future<void> saveCurrentProfile(FabricatorProfileLocalModel model) async {
    final preferences = await SharedPreferences.getInstance();
    await _clearLegacy(preferences);
    final uid = model.userId.trim().isNotEmpty
        ? model.userId.trim()
        : _auth.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) return;
    await preferences.setString(_activeUidKey, uid);
    await preferences.setString(_key(uid), model.encode());
  }

  Future<void> clearCurrentProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final uid = _auth.currentUser?.uid.trim().isNotEmpty == true
        ? _auth.currentUser!.uid.trim()
        : preferences.getString(_activeUidKey)?.trim() ?? '';
    if (uid.isNotEmpty) await preferences.remove(_key(uid));
    await preferences.remove(_activeUidKey);
  }

  Future<void> clearActiveProfileReference() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_activeUidKey);
  }

  Future<void> clearDeletedAccountCaches(String uid) async {
    final normalizedUid = uid.trim();
    if (normalizedUid.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    final prefixes = <String>[
      '$_prefix.$normalizedUid',
      'architectWorkspace.v2.$normalizedUid.',
      'professionalAccess.v2.$normalizedUid.',
      'designer.professionalAccess.v2.$normalizedUid',
    ];
    for (final key in preferences.getKeys()) {
      if (prefixes.any(key.startsWith)) await preferences.remove(key);
    }
    if (preferences.getString(_activeUidKey) == normalizedUid) {
      await preferences.remove(_activeUidKey);
    }
    if (preferences.getString('architectWorkspace.v2.activeUid') ==
        normalizedUid) {
      await preferences.remove('architectWorkspace.v2.activeUid');
    }
  }

  Future<void> _clearLegacy(SharedPreferences preferences) async {
    if (preferences.getBool(_migrationKey) == true) return;
    await preferences.remove(_legacyKey);
    await preferences.setBool(_migrationKey, true);
  }
}

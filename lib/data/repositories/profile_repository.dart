import 'package:app/data/models/user_profile.dart';

abstract class ProfileRepository {
  Future<UserProfile?> fetchProfile(String uid);
  Future<void> upsertProfile(UserProfile profile);
}

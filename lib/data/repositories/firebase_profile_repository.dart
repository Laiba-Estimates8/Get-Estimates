import 'package:app/data/models/user_profile.dart';
import 'package:app/data/repositories/profile_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _profiles =>
      _firestore.collection('profiles');

  @override
  Future<UserProfile?> fetchProfile(String uid) async {
    final doc = await _profiles.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserProfile.fromJson(doc.data()!);
  }

  @override
  Future<void> upsertProfile(UserProfile profile) async {
    await _profiles
        .doc(profile.uid)
        .set(profile.toJson(), SetOptions(merge: true));
  }
}

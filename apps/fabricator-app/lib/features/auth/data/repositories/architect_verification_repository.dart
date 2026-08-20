import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_selector/file_selector.dart';

class ArchitectVerificationRepository {
  ArchitectVerificationRepository._();

  static final instance = ArchitectVerificationRepository._();

  Future<void> submit({
    required String fullName,
    required String studioName,
    required String registrationNumber,
    required String qualification,
    required String experience,
    required String location,
    required String phone,
    required XFile credentialDocument,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in again to continue.');
    final uid = user.uid;
    final fileName = credentialDocument.name.trim().isEmpty
        ? 'architect-credential'
        : credentialDocument.name.trim();
    final storageRef = FirebaseStorage.instance.ref(
      'architects/credentials/$uid/$fileName',
    );
    final upload = await storageRef.putData(
      await credentialDocument.readAsBytes(),
      SettableMetadata(
        contentType: _contentType(fileName),
        customMetadata: {'ownerUid': uid, 'role': 'architect'},
      ),
    );
    final storageUrl = await upload.ref.getDownloadURL();
    final now = FieldValue.serverTimestamp();
    await FirebaseFirestore.instance
        .collection('architect_verification')
        .doc(uid)
        .set({
          'uid': uid,
          'architectId': uid,
          'role': 'architect',
          'fullName': fullName.trim(),
          'studioName': studioName.trim(),
          'registrationNumber': registrationNumber.trim(),
          'qualification': qualification.trim(),
          'experience': experience.trim(),
          'location': location.trim(),
          'phone': phone.trim(),
          'credentialFileName': fileName,
          'credentialStoragePath': upload.ref.fullPath,
          'credentialUrl': storageUrl,
          'status': 'pending',
          'verificationStatus': 'pending',
          'accountStatus': 'verification_pending',
          'submittedAt': now,
          'updatedAt': now,
          'createdAt': now,
          'source': 'fabricator_app_architect_kyc',
        }, SetOptions(merge: true));
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'role': 'architect',
      'roles': FieldValue.arrayUnion(const ['architect']),
      'accountStatus': 'verification_pending',
      'verificationStatus': 'pending',
      'updatedAt': now,
    }, SetOptions(merge: true));
    await FirebaseFirestore.instance
        .collection('architect_public_profiles')
        .doc(uid)
        .set({
          'uid': uid,
          'role': 'architect',
          'verificationStatus': 'pending',
          'profileComplete': false,
          'profileName': fullName.trim(),
          'profileRole': 'Architect & Interior Designer',
          'profileLocation': location.trim(),
          'updatedAt': now,
        }, SetOptions(merge: true));
  }

  String _contentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    return 'image/jpeg';
  }
}

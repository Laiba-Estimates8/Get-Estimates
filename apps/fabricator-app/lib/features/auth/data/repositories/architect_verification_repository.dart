import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cross_file/cross_file.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ArchitectVerificationRepository {
  ArchitectVerificationRepository._();

  static final instance = ArchitectVerificationRepository._();

  Future<String?> currentStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final snapshot = await FirebaseFirestore.instance
        .collection('architect_verification')
        .doc(user.uid)
        .get();
    final data = snapshot.data();
    return (data?['status'] ?? data?['verificationStatus'])
        ?.toString()
        .trim()
        .toLowerCase();
  }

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
    // The upload is the authoritative operation. A download URL is a
    // convenience for clients, but some Storage deployments deny the
    // immediate metadata/read request even after the owner upload succeeds.
    // Keep the secured Storage path so Office Suite can retrieve the document
    // with its authenticated reviewer access, without failing the whole KYC
    // submission when URL generation is unavailable.
    String? storageUrl;
    try {
      storageUrl = await upload.ref.getDownloadURL();
    } on FirebaseException catch (error) {
      if (error.code != 'unauthorized' && error.code != 'object-not-found') {
        rethrow;
      }
    }
    final now = FieldValue.serverTimestamp();
    final verificationPayload = <String, dynamic>{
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
      'status': 'pending',
      'verificationStatus': 'pending',
      'accountStatus': 'verification_pending',
      'submittedAt': now,
      'updatedAt': now,
      'createdAt': now,
      'source': 'fabricator_app_architect_kyc',
    };
    if (storageUrl != null) {
      verificationPayload['credentialUrl'] = storageUrl;
    }
    await FirebaseFirestore.instance
        .collection('architect_verification')
        .doc(uid)
        .set(verificationPayload, SetOptions(merge: true));
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'role': 'architect',
        'roles': FieldValue.arrayUnion(const ['architect']),
        'accountStatus': 'verification_pending',
        'verificationStatus': 'pending',
        'updatedAt': now,
      }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      // Role and approval fields are server-authoritative in the shared user
      // record. The owner KYC document remains the submission authority, so a
      // protected identity-metadata write must not discard a valid upload.
      if (error.code != 'permission-denied') rethrow;
    }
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

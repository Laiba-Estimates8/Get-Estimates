import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FabricatorVerificationSubmission {
  const FabricatorVerificationSubmission({
    required this.companyName,
    required this.companyPersonName,
    required this.ntnNumber,
    required this.fabricatedWorkCategoryCode,
    required this.contactPersonName,
    required this.contactPersonMobileNumber,
    required this.businessLocation,
    required this.licenseFilePath,
    required this.licenseFileName,
  });

  final String companyName;
  final String companyPersonName;
  final String ntnNumber;
  final String fabricatedWorkCategoryCode;
  final String contactPersonName;
  final String contactPersonMobileNumber;
  final String businessLocation;
  final String licenseFilePath;
  final String licenseFileName;
}

class FabricatorVerificationService {
  FabricatorVerificationService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  static final FabricatorVerificationService instance =
      FabricatorVerificationService();

  String _fabricatorTypeFromFabricatedWorkCategory(String code) {
    switch (code.trim()) {
      case 'FWC-1':
        return 'iron_steel';
      case 'FWC-2':
        return 'aluminum_upvc';
      case 'FWC-3':
        return 'ceilings';
      default:
        return '';
    }
  }

  Future<Map<String, String>> _uploadLicense({
    required String uid,
    required FabricatorVerificationSubmission submission,
  }) async {
    final file = File(submission.licenseFilePath);
    if (!await file.exists()) {
      throw StateError('Selected license file could not be found.');
    }
    final safeName = submission.licenseFileName
        .replaceAll(RegExp(r'[^\w.\-]+'), '_')
        .trim();
    final storagePath =
        'fabricators/licenses/$uid/${DateTime.now().millisecondsSinceEpoch}-$safeName';
    final ref = _storage.ref().child(storagePath);
    final metadata = SettableMetadata(
      contentType: safeName.toLowerCase().endsWith('.png')
          ? 'image/png'
          : 'image/jpeg',
    );
    await ref.putFile(file, metadata);
    final url = await ref.getDownloadURL();
    return {'url': url, 'storagePath': storagePath};
  }

  Future<void> submitVerification(
    FabricatorVerificationSubmission submission,
  ) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in again to continue.');
    }

    final uid = user.uid;
    final license = await _uploadLicense(uid: uid, submission: submission);
    final now = FieldValue.serverTimestamp();
    final normalizedPhone = submission.contactPersonMobileNumber.trim();
    final fabricatedWorkCategoryCode = submission.fabricatedWorkCategoryCode
        .trim();
    final mappedFabricatorType = _fabricatorTypeFromFabricatedWorkCategory(
      fabricatedWorkCategoryCode,
    );

    final fabricatorPayload = <String, dynamic>{
      'uid': uid,
      'businessName': submission.companyName.trim(),
      'companyName': submission.companyName.trim(),
      'ownerName': submission.companyPersonName.trim(),
      'companyPersonName': submission.companyPersonName.trim(),
      'ntnNumber': submission.ntnNumber.trim(),
      'fabricatedWorkCategoryCode': fabricatedWorkCategoryCode,
      'fabricatedWorkCategoryLabel': fabricatedWorkCategoryCode,
      'workCategoryCode': fabricatedWorkCategoryCode,
      'workCategoryLabel': fabricatedWorkCategoryCode,
      if (mappedFabricatorType.isNotEmpty)
        'fabricatorType': mappedFabricatorType,
      'contactPersonName': submission.contactPersonName.trim(),
      'phone': normalizedPhone,
      'contactPersonMobileNumber': normalizedPhone,
      'businessAddress': submission.businessLocation.trim(),
      'businessLocation': submission.businessLocation.trim(),
      'legalDocumentUrls': [license['url']],
      'legalDocuments': [
        {
          'url': license['url'],
          'storagePath': license['storagePath'],
          'fileName': submission.licenseFileName,
        },
      ],
      'kycStatus': 'Pending',
      'updatedAt': now,
      'source': 'fabricator_app',
    };

    final verificationPayload = <String, dynamic>{
      'uid': uid,
      'fabricatorId': uid,
      'companyName': submission.companyName.trim(),
      'companyPersonName': submission.companyPersonName.trim(),
      'ntnNumber': submission.ntnNumber.trim(),
      'fabricatedWorkCategoryCode': fabricatedWorkCategoryCode,
      'fabricatedWorkCategoryLabel': fabricatedWorkCategoryCode,
      'workCategoryCode': fabricatedWorkCategoryCode,
      'workCategoryLabel': fabricatedWorkCategoryCode,
      if (mappedFabricatorType.isNotEmpty)
        'fabricatorType': mappedFabricatorType,
      'contactPersonName': submission.contactPersonName.trim(),
      'contactPersonMobileNumber': normalizedPhone,
      'businessLocation': submission.businessLocation.trim(),
      'licenseUrl': license['url'],
      'licenseStoragePath': license['storagePath'],
      'licenseFileName': submission.licenseFileName,
      'status': 'pending',
      'createdAt': now,
      'updatedAt': now,
      'source': 'fabricator_app',
    };

    final batch = _firestore.batch();
    final fabricatorRef = _firestore.collection('fabricators').doc(uid);
    final verificationRef = _firestore
        .collection('fabricators_verification')
        .doc(uid);
    final userRef = _firestore.collection('users').doc(uid);

    batch.set(fabricatorRef, {
      ...fabricatorPayload,
      'createdAt': now,
    }, SetOptions(merge: true));
    batch.set(verificationRef, verificationPayload, SetOptions(merge: true));
    batch.set(userRef, {
      'role': 'fabricator',
      'accountStatus': 'verification_pending',
      'verificationStatus': 'pending',
      'fabricatedWorkCategoryCode': fabricatedWorkCategoryCode,
      'fabricatedWorkCategoryLabel': fabricatedWorkCategoryCode,
      'workCategoryCode': fabricatedWorkCategoryCode,
      'workCategoryLabel': fabricatedWorkCategoryCode,
      if (mappedFabricatorType.isNotEmpty)
        'fabricatorType': mappedFabricatorType,
      'updatedAt': now,
    }, SetOptions(merge: true));

    await batch.commit();
  }
}

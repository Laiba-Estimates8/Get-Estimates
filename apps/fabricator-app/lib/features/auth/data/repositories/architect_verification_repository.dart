import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cross_file/cross_file.dart';
import 'package:app/features/auth/data/repositories/firestore_auth_route_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ArchitectVerificationRepository {
  ArchitectVerificationRepository._();

  static final instance = ArchitectVerificationRepository._();

  Future<String?> currentStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final snapshots = await Future.wait([
      FirebaseFirestore.instance
          .collection('architect_verification')
          .doc(user.uid)
          .get(),
      FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
    ]);
    final status = resolveArchitectVerificationStatus(
      verificationData: snapshots[0].data(),
      userData: snapshots[1].data(),
    );
    return status.isEmpty ? null : status;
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
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null) throw StateError('Sign in again to continue.');
    await user.reload();
    final activeUser = auth.currentUser;
    if (activeUser == null || activeUser.uid != user.uid) {
      throw StateError('Your session changed. Sign in again to continue.');
    }
    await activeUser.getIdToken();

    final uid = activeUser.uid;
    final verificationRef = FirebaseFirestore.instance
        .collection('architect_verification')
        .doc(uid);
    final previous = await verificationRef.get();
    final previousData = previous.data();
    final previousStatus = previousData?['status'];
    if (previous.exists &&
        previousStatus != 'rejected' &&
        previousStatus != 'not_submitted') {
      throw StateError(
        'Your verification is already submitted. Contact support for changes.',
      );
    }
    final revision =
        (previousData?['submissionRevision'] as num?)?.toInt() ?? 0;
    final originalName = credentialDocument.name.trim().isEmpty
        ? 'architect-credential.jpg'
        : credentialDocument.name.trim();
    final safeName = originalName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final fileName = '${DateTime.now().millisecondsSinceEpoch}-$safeName';
    final bytes = await credentialDocument.readAsBytes();
    if (bytes.isEmpty) {
      throw StateError('The selected verification document is empty.');
    }
    if (bytes.length > 10 * 1024 * 1024) {
      throw StateError('The verification document must be 10 MB or smaller.');
    }
    final storage = _configuredStorage();
    final leaseRef = FirebaseFirestore.instance
        .collection('designer_kyc_upload_leases')
        .doc();
    final storagePath =
        'architects/credentials_leased/$uid/${leaseRef.id}/document';
    // A server-acknowledged lease must exist before any bytes leave the device.
    // On interruption, leave it pending for the server; never delete on timeout.
    await leaseRef.set({
      'schemaVersion': 1,
      'ownerUid': uid,
      'storagePath': storagePath,
      'state': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    final metadata = SettableMetadata(
      contentType: _contentType(originalName),
      customMetadata: {
        'ownerUid': uid,
        'role': 'architect',
        'kycLeaseId': leaseRef.id,
        'kycLeaseVersion': '1',
      },
    );
    final upload = await _uploadCredential(
      user: activeUser,
      storage: storage,
      storagePath: storagePath,
      bytes: bytes,
      metadata: metadata,
    );
    if (auth.currentUser?.uid != uid) {
      throw StateError('Your session changed. Sign in again to continue.');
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
      'credentialUploadLeaseId': leaseRef.id,
      'status': 'pending',
      'verificationStatus': 'pending',
      'accountStatus': 'verification_pending',
      'submittedAt': now,
      'updatedAt': now,
      'createdAt': previousData?['createdAt'] ?? now,
      'submissionRevision': revision + 1,
      'source': 'fabricator_app_architect_kyc',
    };
    await FirebaseFirestore.instance
        .runTransaction((transaction) async {
          final latest = await transaction.get(verificationRef);
          final lease = await transaction.get(leaseRef);
          if (lease.data()?['state'] != 'pending') {
            throw StateError('This upload expired. Select the document again.');
          }
          if (auth.currentUser?.uid != uid ||
              latest.data()?['status'] != previousStatus ||
              ((latest.data()?['submissionRevision'] as num?)?.toInt() ?? 0) !=
                  revision) {
            throw StateError(
              'Verification changed. Refresh before submitting again.',
            );
          }
          // Replace to clear prior review metadata, but retain the immutable object
          // from the previous revision in Storage for reviewer audit access.
          transaction.set(verificationRef, verificationPayload);
          transaction.update(leaseRef, {
            'state': 'attached',
            'attachedAt': now,
            'submissionRevision': revision + 1,
          });
        })
        .timeout(const Duration(seconds: 30));
  }

  String _contentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    return 'image/jpeg';
  }

  FirebaseStorage _configuredStorage() {
    final configuredBucket = Firebase.app().options.storageBucket?.trim();
    if (configuredBucket == null || configuredBucket.isEmpty) {
      return FirebaseStorage.instance;
    }
    final bucket = configuredBucket.startsWith('gs://')
        ? configuredBucket
        : 'gs://$configuredBucket';
    return FirebaseStorage.instanceFor(bucket: bucket);
  }

  Future<TaskSnapshot> _uploadCredential({
    required User user,
    required FirebaseStorage storage,
    required String storagePath,
    required Uint8List bytes,
    required SettableMetadata metadata,
  }) async {
    Future<TaskSnapshot> upload() =>
        storage.ref().child(storagePath).putData(bytes, metadata);

    try {
      return await upload();
    } on FirebaseException catch (error) {
      if (error.code != 'unauthorized') rethrow;

      // A phone/custom-token sign-in can finish immediately before Storage
      // observes the new Firebase Auth token. Force one fresh token and retry
      // the same owner-scoped upload once.
      await user.getIdToken(true);
      return upload();
    }
  }
}

import 'dart:io';

import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:app/features/auth/domain/repositories/fabricator_verification_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class FabricatorVerificationRepositoryImpl
    implements FabricatorVerificationRepository {
  FabricatorVerificationRepositoryImpl({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? _buildStorageInstance(),
       _defaultStorage = FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseStorage _defaultStorage;
  static const bool _kEnableDebugStorageProbe = false;
  static const int _maxRegistrationDocumentBytes = 5 * 1024 * 1024;

  static String resolvedStorageBucketLabel() {
    final bucket = Firebase.app().options.storageBucket;
    if (bucket == null || bucket.trim().isEmpty) {
      return 'default-instance';
    }
    return bucket.startsWith('gs://') ? bucket : 'gs://$bucket';
  }

  static FirebaseStorage _buildStorageInstance() {
    final normalizedBucket = resolvedStorageBucketLabel();
    if (normalizedBucket == 'default-instance') {
      return FirebaseStorage.instance;
    }
    return FirebaseStorage.instanceFor(bucket: normalizedBucket);
  }

  String _storageLabel(FirebaseStorage storage) {
    return identical(storage, _defaultStorage)
        ? 'default-instance'
        : 'explicit-instance';
  }

  Future<Map<String, dynamic>> _loadRuntimeUserDoc(String uid) async {
    try {
      final snapshot = await _firestore.collection('users').doc(uid).get();
      return snapshot.data() ?? const <String, dynamic>{};
    } catch (error, stackTrace) {
      appDebugLog(
        '[FabricatorVerification][Storage] Runtime user lookup failed: '
        '${error.runtimeType}.',
      );
      appDebugStack(
        label:
            '[FabricatorVerification][Storage] Runtime user-doc lookup stack',
        stackTrace: stackTrace,
        maxFrames: 8,
      );
      return const <String, dynamic>{};
    }
  }

  void _logStorageContext({
    required User user,
    required String stage,
    required FirebaseStorage storage,
    required String storagePath,
    required String fileName,
    required int byteLength,
    required String contentType,
    Map<String, dynamic>? userData,
    Object? error,
  }) {
    final extension = fileName.contains('.')
        ? fileName.substring(fileName.lastIndexOf('.') + 1).toLowerCase()
        : 'unknown';
    appDebugLog(
      '[FabricatorVerification][Storage][$stage] '
      'uid=${FabricatorLogger.redactUid(user.uid)} '
      'storageAttempt=${_storageLabel(storage)} '
      'extension=$extension '
      'byteLength=$byteLength '
      'contentType=$contentType '
      'failed=${error != null}',
    );
  }

  Future<void> _runDebugStorageProbe({
    required User user,
    required FirebaseStorage storage,
    required String storageRootPath,
    required Map<String, dynamic> userData,
  }) async {
    if (!kDebugMode) return;

    final probePath =
        '$storageRootPath/_probe/${DateTime.now().millisecondsSinceEpoch}.png';
    final probeRef = storage.ref().child(probePath);
    final probeBytes = Uint8List.fromList(const <int>[
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
      0,
      0,
      0,
      13,
      73,
      72,
      68,
      82,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      1,
      8,
      6,
      0,
      0,
      0,
      31,
      21,
      196,
      137,
      0,
      0,
      0,
      13,
      73,
      68,
      65,
      84,
      120,
      156,
      99,
      248,
      255,
      255,
      63,
      0,
      5,
      254,
      2,
      254,
      167,
      53,
      129,
      132,
      0,
      0,
      0,
      0,
      73,
      69,
      78,
      68,
      174,
      66,
      96,
      130,
    ]);
    final probeMetadata = SettableMetadata(contentType: 'image/png');

    _logStorageContext(
      user: user,
      stage: 'probe-start',
      storage: storage,
      storagePath: probePath,
      fileName: '_probe.png',
      byteLength: probeBytes.length,
      contentType: probeMetadata.contentType ?? 'image/png',
      userData: userData,
    );

    try {
      await probeRef.putData(probeBytes, probeMetadata);
      appDebugLog(
        '[FabricatorVerification][Storage][probe-success] byteLength=${probeBytes.length}',
      );
    } on FirebaseException catch (error, stackTrace) {
      _logStorageContext(
        user: user,
        stage: 'probe-failure',
        storage: storage,
        storagePath: probePath,
        fileName: '_probe.png',
        byteLength: probeBytes.length,
        contentType: probeMetadata.contentType ?? 'image/png',
        userData: userData,
        error: 'code=${error.code} message=${error.message}',
      );
      appDebugStack(
        label: '[FabricatorVerification][Storage] Probe failure stack',
        stackTrace: stackTrace,
        maxFrames: 12,
      );
      rethrow;
    }
  }

  Future<void> _runStorageProbeWithFallback({
    required User user,
    required String storageRootPath,
    required Map<String, dynamic> userData,
  }) async {
    if (!kDebugMode || !_kEnableDebugStorageProbe) return;

    try {
      await _runDebugStorageProbe(
        user: user,
        storage: _storage,
        storageRootPath: storageRootPath,
        userData: userData,
      );
      return;
    } catch (error, stackTrace) {
      appDebugLog(
        '[FabricatorVerification][Storage][probe-fallback] '
        'primaryAttempt=${_storageLabel(_storage)} '
        'fallbackAttempt=${_storageLabel(_defaultStorage)} '
        'errorType=${error.runtimeType}',
      );
      appDebugStack(
        label: '[FabricatorVerification][Storage] Probe primary-attempt stack',
        stackTrace: stackTrace,
        maxFrames: 8,
      );
    }

    try {
      await _runDebugStorageProbe(
        user: user,
        storage: _defaultStorage,
        storageRootPath: storageRootPath,
        userData: userData,
      );
    } catch (error, stackTrace) {
      appDebugLog(
        '[FabricatorVerification][Storage][probe-skipped] '
        'storageAttempt=${_storageLabel(_defaultStorage)} '
        'errorType=${error.runtimeType}',
      );
      appDebugStack(
        label: '[FabricatorVerification][Storage] Probe fallback-attempt stack',
        stackTrace: stackTrace,
        maxFrames: 8,
      );
    }
  }

  Future<Map<String, dynamic>> _uploadWithStorageAttempt({
    required FirebaseStorage storage,
    required User user,
    required Map<String, dynamic> userData,
    required String storagePath,
    required String safeName,
    required Uint8List bytes,
    required SettableMetadata? metadata,
  }) async {
    final ref = storage.ref().child(storagePath);
    final contentType = metadata?.contentType?.trim().isNotEmpty == true
        ? metadata!.contentType!
        : 'application/octet-stream';

    _logStorageContext(
      user: user,
      stage: 'upload-start',
      storage: storage,
      storagePath: storagePath,
      fileName: safeName,
      byteLength: bytes.length,
      contentType: contentType,
      userData: userData,
    );

    try {
      if (metadata == null) {
        await ref.putData(bytes);
      } else {
        await ref.putData(bytes, metadata);
      }
    } on FirebaseException catch (error, stackTrace) {
      _logStorageContext(
        user: user,
        stage: 'upload-failure',
        storage: storage,
        storagePath: storagePath,
        fileName: safeName,
        byteLength: bytes.length,
        contentType: contentType,
        userData: userData,
        error: 'code=${error.code} message=${error.message}',
      );
      appDebugStack(
        label: '[FabricatorVerification][Storage] Upload failure stack',
        stackTrace: stackTrace,
        maxFrames: 12,
      );
      rethrow;
    }

    _logStorageContext(
      user: user,
      stage: 'upload-success',
      storage: storage,
      storagePath: storagePath,
      fileName: safeName,
      byteLength: bytes.length,
      contentType: contentType,
      userData: userData,
    );
    return {
      'storagePath': storagePath,
      'fileName': safeName,
      'contentType': contentType,
      'byteLength': bytes.length,
      'uploadedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  Future<void> _refreshAuthTokenForStorage(
    User user, {
    bool force = false,
  }) async {
    try {
      final token = await user.getIdToken(force);
      appDebugLog(
        '[FabricatorVerification][Storage][auth-refresh] '
        'uid=${user.uid} forced=$force tokenPresent=${token != null && token.isNotEmpty}',
      );
    } on FirebaseAuthException catch (error, stackTrace) {
      appDebugLog(
        '[FabricatorVerification][Storage][auth-refresh-failure] '
        'uid=${FabricatorLogger.redactUid(user.uid)} forced=$force errorCode=${error.code}',
      );
      appDebugStack(
        label: '[FabricatorVerification][Storage] Auth refresh failure stack',
        stackTrace: stackTrace,
        maxFrames: 8,
      );
      rethrow;
    }
  }

  Future<void> _setFirestoreDocWithLogging({
    required String label,
    required DocumentReference<Map<String, dynamic>> reference,
    required Map<String, dynamic> payload,
  }) async {
    appDebugLog(
      '[FabricatorVerification][Firestore][write-start] '
      'label=$label keys=${payload.keys.toList()}',
    );
    try {
      await reference.set(payload, SetOptions(merge: true));
      appDebugLog(
        '[FabricatorVerification][Firestore][write-success] '
        'label=$label',
      );
    } on FirebaseException catch (error, stackTrace) {
      appDebugLog(
        '[FabricatorVerification][Firestore][write-failure] '
        'label=$label errorCode=${error.code}',
      );
      appDebugStack(
        label: '[FabricatorVerification][Firestore] Write failure stack',
        stackTrace: stackTrace,
        maxFrames: 12,
      );
      rethrow;
    }
  }

  Future<bool?> _readDocumentExistsIfAllowed({
    required String label,
    required DocumentReference<Map<String, dynamic>> reference,
  }) async {
    appDebugLog(
      '[FabricatorVerification][Firestore][prefetch-start] '
      'label=$label',
    );
    try {
      final snapshot = await reference.get();
      appDebugLog(
        '[FabricatorVerification][Firestore][prefetch-success] '
        'label=$label exists=${snapshot.exists}',
      );
      return snapshot.exists;
    } on FirebaseException catch (error, stackTrace) {
      appDebugLog(
        '[FabricatorVerification][Firestore][prefetch-failure] '
        'label=$label errorCode=${error.code}',
      );
      appDebugStack(
        label: '[FabricatorVerification][Firestore] Prefetch failure stack',
        stackTrace: stackTrace,
        maxFrames: 8,
      );
      return null;
    }
  }

  Future<Map<String, dynamic>> _uploadRegistrationDocument({
    required User user,
    required SelectedRegistrationDocument document,
  }) async {
    final file = File(document.filePath);
    if (!await file.exists()) {
      throw StateError('Selected registration document could not be found.');
    }

    final safeName = document.fileName
        .replaceAll(RegExp(r'[^\w.\-]+'), '_')
        .trim();
    final uid = user.uid;
    final userData = await _loadRuntimeUserDoc(uid);
    final normalizedRole = (userData['role'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final roleAllowed =
        normalizedRole == 'fabricator' ||
        normalizedRole == 'admin' ||
        normalizedRole == 'super_admin' ||
        normalizedRole == 'support';
    if (!roleAllowed) {
      throw StateError(
        'This signed-in account is not a fabricator account. Please sign in with the phone number linked to your fabricator profile and try again.',
      );
    }
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final primaryStorageRootPath = 'fabricators/licenses/$uid';
    final primaryStoragePath = '$primaryStorageRootPath/$timestamp-$safeName';
    final fallbackStorageRootPath = 'support/$uid/fabricator_verification';
    final fallbackStoragePath = '$fallbackStorageRootPath/$timestamp-$safeName';
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.length > _maxRegistrationDocumentBytes) {
      throw StateError('Each registration document must be 5 MB or smaller.');
    }
    if (!_isAllowedRegistrationDocumentType(document.contentType)) {
      throw StateError('Please select a PDF, JPG, or PNG file.');
    }
    final metadata = SettableMetadata(contentType: document.contentType);

    await _refreshAuthTokenForStorage(user);
    await _runStorageProbeWithFallback(
      user: user,
      userData: userData,
      storageRootPath: primaryStorageRootPath,
    );

    try {
      return await _uploadWithStorageAttempt(
        storage: _storage,
        user: user,
        userData: userData,
        storagePath: primaryStoragePath,
        safeName: safeName,
        bytes: bytes,
        metadata: metadata,
      );
    } on FirebaseException catch (primaryError, primaryStackTrace) {
      appDebugLog(
        '[FabricatorVerification][Storage][upload-fallback] '
        'primaryAttempt=${_storageLabel(_storage)} '
        'fallbackAttempt=${_storageLabel(_defaultStorage)} '
        'primaryErrorCode=${primaryError.code}',
      );
      appDebugStack(
        label: '[FabricatorVerification][Storage] Upload primary-attempt stack',
        stackTrace: primaryStackTrace,
        maxFrames: 8,
      );
      if (primaryError.code == 'unauthorized') {
        await _refreshAuthTokenForStorage(user, force: true);
      }
    }

    try {
      appDebugLog(
        '[FabricatorVerification][Storage][path-fallback] '
        'usingFallback=true',
      );
      return await _uploadWithStorageAttempt(
        storage: _defaultStorage,
        user: user,
        userData: userData,
        storagePath: fallbackStoragePath,
        safeName: safeName,
        bytes: bytes,
        metadata: metadata,
      );
    } on FirebaseException catch (fallbackError, fallbackStackTrace) {
      appDebugLog(
        '[FabricatorVerification][Storage][upload-fallback-no-metadata] '
        'storageAttempt=${_storageLabel(_defaultStorage)} '
        'fallbackErrorCode=${fallbackError.code}',
      );
      appDebugStack(
        label:
            '[FabricatorVerification][Storage] Upload fallback-attempt stack',
        stackTrace: fallbackStackTrace,
        maxFrames: 8,
      );
      if (fallbackError.code == 'unauthorized') {
        await _refreshAuthTokenForStorage(user, force: true);
      }
    }

    return _uploadWithStorageAttempt(
      storage: _defaultStorage,
      user: user,
      userData: userData,
      storagePath: fallbackStoragePath,
      safeName: safeName,
      bytes: bytes,
      metadata: null,
    );
  }

  Future<List<Map<String, dynamic>>> _uploadRegistrationDocuments({
    required User user,
    required FabricatorVerificationSubmission submission,
  }) async {
    final documents = submission.registrationDocuments.isNotEmpty
        ? submission.registrationDocuments
        : <SelectedRegistrationDocument>[
            SelectedRegistrationDocument(
              filePath: submission.licenseFilePath,
              fileName: submission.licenseFileName,
              byteLength: 0,
              contentType: _contentTypeForFileName(submission.licenseFileName),
            ),
          ];
    final uploaded = <Map<String, dynamic>>[];
    for (final document in documents) {
      uploaded.add(
        await _uploadRegistrationDocument(user: user, document: document),
      );
    }
    return uploaded;
  }

  String _contentTypeForFileName(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    return 'application/octet-stream';
  }

  bool _isAllowedRegistrationDocumentType(String contentType) {
    final normalized = contentType.trim().toLowerCase();
    return normalized == 'application/pdf' ||
        normalized == 'image/png' ||
        normalized == 'image/jpeg';
  }

  @override
  Future<void> submitVerification(
    FabricatorVerificationSubmission submission,
  ) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in again to continue.');
    }

    final uid = user.uid;
    final registrationDocuments = await _uploadRegistrationDocuments(
      user: user,
      submission: submission,
    );
    final firstDocument = registrationDocuments.first;
    final now = FieldValue.serverTimestamp();
    final normalizedPhone = submission.contactPersonMobileNumber.trim();
    final workCategoryCode = submission.workCategoryCode.trim().toUpperCase();
    final verificationReference = _firestore
        .collection('fabricators_verification')
        .doc(uid);
    final userReference = _firestore.collection('users').doc(uid);
    final existingSnapshots = await Future.wait([
      _readDocumentExistsIfAllowed(
        label: 'fabricator_verification',
        reference: verificationReference,
      ),
    ]);
    final verificationExists = existingSnapshots[0];
    final userSnapshot = await userReference.get();
    final existingUserData = userSnapshot.data() ?? const <String, dynamic>{};

    final verificationPayload = <String, dynamic>{
      'uid': uid,
      'fabricatorId': uid,
      'companyName': submission.companyName.trim(),
      'companyPersonName': submission.companyPersonName.trim(),
      'ntnNumber': submission.ntnNumber.trim(),
      'workCategoryCode': workCategoryCode,
      'contactPersonName': submission.contactPersonName.trim(),
      'contactPersonMobileNumber': normalizedPhone,
      'businessLocation': submission.businessLocation.trim(),
      'licenseStoragePath': firstDocument['storagePath'],
      'licenseFileName': firstDocument['fileName'],
      'registrationDocuments': registrationDocuments,
      'updatedAt': now,
      'source': 'fabricator_app',
    };
    if (verificationExists != true) {
      verificationPayload['status'] = 'pending';
      verificationPayload['createdAt'] = now;
    }

    await _setFirestoreDocWithLogging(
      label: 'fabricator_verification',
      reference: verificationReference,
      payload: verificationPayload,
    );
    await _setFirestoreDocWithLogging(
      label: 'user_profile',
      reference: userReference,
      payload: {
        'roles': mergeStoredRolesForWrite(
          existingUserData,
          addRoles: const <String>['fabricator'],
        ),
        'accountStatus': 'verification_pending',
        'verificationStatus': 'pending',
        'workCategoryCode': workCategoryCode,
        if ((existingUserData['role'] ?? '').toString().trim().isEmpty)
          'role': 'fabricator',
        'updatedAt': now,
      },
    );
  }
}

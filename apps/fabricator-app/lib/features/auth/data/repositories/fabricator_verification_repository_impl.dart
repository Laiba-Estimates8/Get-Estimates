import 'dart:io';

import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:app/features/auth/domain/repositories/fabricator_verification_repository.dart';
import 'package:app/shared/config/fabricator_category_map.dart';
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
        '[FabricatorVerification][Storage] Could not load users/$uid for runtime diagnostics: $error',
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
    final app = Firebase.app();
    final role = (userData?['role'] ?? '').toString();
    final accountStatus = (userData?['accountStatus'] ?? '').toString();
    final verificationStatus = (userData?['verificationStatus'] ?? '')
        .toString();
    appDebugLog(
      '[FabricatorVerification][Storage][$stage] '
      'app=${app.name} '
      'projectId=${app.options.projectId} '
      'storageBucketOption=${app.options.storageBucket} '
      'storageBucketResolved=${resolvedStorageBucketLabel()} '
      'uid=${user.uid} '
      'authPhone=${FabricatorLogger.redactPhone(user.phoneNumber)} '
      'authEmail=${FabricatorLogger.redactEmail(user.email)} '
      'storageAttempt=${_storageLabel(storage)} '
      'userRole=$role '
      'accountStatus=$accountStatus '
      'verificationStatus=$verificationStatus '
      'storagePath=$storagePath '
      'fileName=$fileName '
      'byteLength=$byteLength '
      'contentType=$contentType '
      'usingExplicitInstance=${resolvedStorageBucketLabel() != 'default-instance'}'
      '${error != null ? ' error=$error' : ''}',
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
        '[FabricatorVerification][Storage][probe-success] storagePath=$probePath byteLength=${probeBytes.length}',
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
        'error=$error',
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
        'error=$error',
      );
      appDebugStack(
        label: '[FabricatorVerification][Storage] Probe fallback-attempt stack',
        stackTrace: stackTrace,
        maxFrames: 8,
      );
    }
  }

  Future<Map<String, String>> _uploadWithStorageAttempt({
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

    final url = await ref.getDownloadURL();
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
    return {'url': url, 'storagePath': storagePath};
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
        'uid=${user.uid} forced=$force error=code=${error.code} message=${error.message}',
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
      'label=$label path=${reference.path} keys=${payload.keys.toList()}',
    );
    try {
      await reference.set(payload, SetOptions(merge: true));
      appDebugLog(
        '[FabricatorVerification][Firestore][write-success] '
        'label=$label path=${reference.path}',
      );
    } on FirebaseException catch (error, stackTrace) {
      appDebugLog(
        '[FabricatorVerification][Firestore][write-failure] '
        'label=$label path=${reference.path} '
        'error=code=${error.code} message=${error.message}',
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
      'label=$label path=${reference.path}',
    );
    try {
      final snapshot = await reference.get();
      appDebugLog(
        '[FabricatorVerification][Firestore][prefetch-success] '
        'label=$label path=${reference.path} exists=${snapshot.exists}',
      );
      return snapshot.exists;
    } on FirebaseException catch (error, stackTrace) {
      appDebugLog(
        '[FabricatorVerification][Firestore][prefetch-failure] '
        'label=$label path=${reference.path} '
        'error=code=${error.code} message=${error.message}',
      );
      appDebugStack(
        label: '[FabricatorVerification][Firestore] Prefetch failure stack',
        stackTrace: stackTrace,
        maxFrames: 8,
      );
      return null;
    }
  }

  Future<Map<String, String>> _uploadLicense({
    required User user,
    required FabricatorVerificationSubmission submission,
  }) async {
    final file = File(submission.licenseFilePath);
    if (!await file.exists()) {
      throw StateError('Selected license file could not be found.');
    }

    final safeName = submission.licenseFileName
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
    final metadata = SettableMetadata(
      contentType: safeName.toLowerCase().endsWith('.png')
          ? 'image/png'
          : 'image/jpeg',
    );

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
        'primaryError=code=${primaryError.code} message=${primaryError.message}',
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
        'from=$primaryStoragePath to=$fallbackStoragePath',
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
        'fallbackError=code=${fallbackError.code} message=${fallbackError.message}',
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

  @override
  Future<void> submitVerification(
    FabricatorVerificationSubmission submission,
  ) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in again to continue.');
    }

    final uid = user.uid;
    final license = await _uploadLicense(user: user, submission: submission);
    final now = FieldValue.serverTimestamp();
    final normalizedPhone = submission.contactPersonMobileNumber.trim();
    final fabricatedWorkCategoryCode = submission.fabricatedWorkCategoryCode
        .trim();
    final fabricatedWorkCategoryLabel =
        FabricatorCategoryMap.labelForWorkCategoryCode(
          fabricatedWorkCategoryCode,
        );
    final mappedFabricatorType =
        FabricatorCategoryMap.tradeTypeForWorkCategoryCode(
          fabricatedWorkCategoryCode,
        );
    final fabricatorReference = _firestore.collection('fabricators').doc(uid);
    final verificationReference = _firestore
        .collection('fabricators_verification')
        .doc(uid);
    final userReference = _firestore.collection('users').doc(uid);
    final existingSnapshots = await Future.wait([
      _readDocumentExistsIfAllowed(
        label: 'fabricator_profile',
        reference: fabricatorReference,
      ),
      _readDocumentExistsIfAllowed(
        label: 'fabricator_verification',
        reference: verificationReference,
      ),
    ]);
    final fabricatorExists = existingSnapshots[0];
    final verificationExists = existingSnapshots[1];
    final userSnapshot = await userReference.get();
    final existingUserData = userSnapshot.data() ?? const <String, dynamic>{};

    final fabricatorPayload = <String, dynamic>{
      'uid': uid,
      'businessName': submission.companyName.trim(),
      'companyName': submission.companyName.trim(),
      'ownerName': submission.companyPersonName.trim(),
      'companyPersonName': submission.companyPersonName.trim(),
      'ntnNumber': submission.ntnNumber.trim(),
      'fabricatedWorkCategoryCode': fabricatedWorkCategoryCode,
      'fabricatedWorkCategoryLabel': fabricatedWorkCategoryLabel,
      'workCategoryCode': fabricatedWorkCategoryCode,
      'workCategoryLabel': fabricatedWorkCategoryLabel,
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
      'kycStatus': 'pending',
      'updatedAt': now,
      'source': 'fabricator_app',
    };
    if (fabricatorExists != true) {
      fabricatorPayload['createdAt'] = now;
    }

    final verificationPayload = <String, dynamic>{
      'uid': uid,
      'fabricatorId': uid,
      'companyName': submission.companyName.trim(),
      'companyPersonName': submission.companyPersonName.trim(),
      'ntnNumber': submission.ntnNumber.trim(),
      'fabricatedWorkCategoryCode': fabricatedWorkCategoryCode,
      'fabricatedWorkCategoryLabel': fabricatedWorkCategoryLabel,
      'workCategoryCode': fabricatedWorkCategoryCode,
      'workCategoryLabel': fabricatedWorkCategoryLabel,
      if (mappedFabricatorType.isNotEmpty)
        'fabricatorType': mappedFabricatorType,
      'contactPersonName': submission.contactPersonName.trim(),
      'contactPersonMobileNumber': normalizedPhone,
      'businessLocation': submission.businessLocation.trim(),
      'licenseUrl': license['url'],
      'licenseStoragePath': license['storagePath'],
      'licenseFileName': submission.licenseFileName,
      'status': 'pending',
      'updatedAt': now,
      'source': 'fabricator_app',
    };
    if (verificationExists != true) {
      verificationPayload['createdAt'] = now;
    }

    await _setFirestoreDocWithLogging(
      label: 'fabricator_profile',
      reference: fabricatorReference,
      payload: fabricatorPayload,
    );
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
        'fabricatedWorkCategoryCode': fabricatedWorkCategoryCode,
        'fabricatedWorkCategoryLabel': fabricatedWorkCategoryLabel,
        'workCategoryCode': fabricatedWorkCategoryCode,
        'workCategoryLabel': fabricatedWorkCategoryLabel,
        if (mappedFabricatorType.isNotEmpty)
          'fabricatorType': mappedFabricatorType,
        if ((existingUserData['role'] ?? '').toString().trim().isEmpty)
          'role': 'fabricator',
        'updatedAt': now,
      },
    );
  }
}

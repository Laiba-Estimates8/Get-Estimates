import 'dart:io';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/features/auth/data/mappers/synthetic_auth_email.dart';
import 'package:app/features/profile/data/models/fabricator_profile_remote_model.dart';
import 'package:app/features/profile/domain/entities/update_fabricator_profile_input.dart';
import 'package:app/shared/config/fabricator_category_map.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(
    this._auth,
    this._firestore, [
    FirebaseStorage? storage,
  ]) : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  static const String _publicProfileBaseUrl =
      'https://getestimates.pk/profile/fabricator';

  Future<String> resolveCurrentUserId() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Sign in again to continue.',
      );
    }
    return user.uid;
  }

  Future<FabricatorProfileRemoteModel> loadProfile({
    String? userId,
    Source source = Source.serverAndCache,
  }) async {
    final currentUser = _auth.currentUser;
    final targetUserId = userId ?? currentUser?.uid;
    if (targetUserId == null || targetUserId.isEmpty) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Sign in again to continue.',
      );
    }

    User? authUser = currentUser;
    if (currentUser != null && currentUser.uid == targetUserId) {
      try {
        await currentUser.reload();
        authUser = _auth.currentUser ?? currentUser;
      } catch (_) {}
    } else {
      authUser = null;
    }

    final traceId = FabricatorLogger.traceId('profile');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.info('firestore_query_start', {
      'feature': 'profile',
      'route': 'profile',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': targetUserId,
      'source': source.name,
      'traceId': traceId,
    });
    final userSnapshot = await _firestore
        .collection('users')
        .doc(targetUserId)
        .get(GetOptions(source: source));
    FabricatorLogger.info(
      userSnapshot.exists ? 'firestore_query_success' : 'firestore_query_empty',
      {
        'feature': 'profile',
        'route': 'profile',
        'collection': 'users',
        'documentPath': 'users/{uid}',
        'uid': targetUserId,
        'source': source.name,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
      },
    );
    Map<String, dynamic>? fabricatorData;
    Map<String, dynamic>? verificationData;
    final fabricatorStopwatch = Stopwatch()..start();
    try {
      FabricatorLogger.info('firestore_query_start', {
        'feature': 'profile',
        'route': 'profile',
        'collection': 'fabricators',
        'documentPath': 'fabricators/{uid}',
        'uid': targetUserId,
        'source': source.name,
        'traceId': traceId,
      });
      final fabricatorSnapshot = await _firestore
          .collection('fabricators')
          .doc(targetUserId)
          .get(GetOptions(source: source));
      FabricatorLogger.info(
        fabricatorSnapshot.exists
            ? 'firestore_query_success'
            : 'firestore_query_empty',
        {
          'feature': 'profile',
          'route': 'profile',
          'collection': 'fabricators',
          'documentPath': 'fabricators/{uid}',
          'uid': targetUserId,
          'source': source.name,
          'durationMs': fabricatorStopwatch.elapsedMilliseconds,
          'traceId': traceId,
        },
      );
      fabricatorData = fabricatorSnapshot.data();
    } on FirebaseException catch (error) {
      FabricatorLogger.error('firestore_query_error', {
        'feature': 'profile',
        'route': 'profile',
        'collection': 'fabricators',
        'documentPath': 'fabricators/{uid}',
        'uid': targetUserId,
        'traceId': traceId,
        'durationMs': fabricatorStopwatch.elapsedMilliseconds,
        'errorCode': error.code,
      });
      fabricatorData = null;
    }
    final verificationStopwatch = Stopwatch()..start();
    try {
      FabricatorLogger.info('firestore_query_start', {
        'feature': 'profile',
        'route': 'profile',
        'collection': 'fabricators_verification',
        'documentPath': 'fabricators_verification/{uid}',
        'uid': targetUserId,
        'source': source.name,
        'traceId': traceId,
      });
      final verificationSnapshot = await _firestore
          .collection('fabricators_verification')
          .doc(targetUserId)
          .get(GetOptions(source: source));
      FabricatorLogger.info(
        verificationSnapshot.exists
            ? 'firestore_query_success'
            : 'firestore_query_empty',
        {
          'feature': 'profile',
          'route': 'profile',
          'collection': 'fabricators_verification',
          'documentPath': 'fabricators_verification/{uid}',
          'uid': targetUserId,
          'source': source.name,
          'durationMs': verificationStopwatch.elapsedMilliseconds,
          'traceId': traceId,
        },
      );
      verificationData = verificationSnapshot.data();
    } on FirebaseException catch (error) {
      FabricatorLogger.error('firestore_query_error', {
        'feature': 'profile',
        'route': 'profile',
        'collection': 'fabricators_verification',
        'documentPath': 'fabricators_verification/{uid}',
        'uid': targetUserId,
        'traceId': traceId,
        'durationMs': verificationStopwatch.elapsedMilliseconds,
        'errorCode': error.code,
      });
      verificationData = null;
    }
    final profile = _composeProfile(
      userId: targetUserId,
      authUser: authUser,
      userData: userSnapshot.data(),
      fabricatorData: fabricatorData,
      verificationData: verificationData,
    );
    if (currentUser != null && currentUser.uid == targetUserId) {
      await _syncPublicProfileFromCurrentState(
        uid: targetUserId,
        profile: profile,
        userData: userSnapshot.data(),
      );
    }
    return profile;
  }

  Future<FabricatorProfileRemoteModel> loadPublicProfileBySlug(
    String slug,
  ) async {
    final normalizedSlug = slug.trim().toLowerCase();
    if (normalizedSlug.isEmpty) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Public profile slug is missing.',
      );
    }

    final slugQuery = await _firestore
        .collection('fabricators')
        .where('slug', isEqualTo: normalizedSlug)
        .limit(1)
        .get();
    final snapshot = slugQuery.docs.isNotEmpty
        ? slugQuery.docs.first
        : await _firestore.collection('fabricators').doc(normalizedSlug).get();
    if (!snapshot.exists) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Public profile not found.',
      );
    }
    final data = snapshot.data();
    return _composeProfile(
      userId: snapshot.id,
      authUser: null,
      userData: data,
      fabricatorData: data,
      verificationData: null,
    );
  }

  Stream<FabricatorProfileRemoteModel> watchProfile({String? userId}) async* {
    final currentUserId = userId ?? await resolveCurrentUserId();
    final authUser = _auth.currentUser?.uid == currentUserId
        ? _auth.currentUser
        : null;
    final traceId = FabricatorLogger.traceId('profile-watch');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.info('firestore_stream_subscribe', {
      'feature': 'profile',
      'route': 'profile',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': currentUserId,
      'traceId': traceId,
    });
    await for (final snapshot
        in _firestore.collection('users').doc(currentUserId).snapshots()) {
      FabricatorLogger.info(
        snapshot.exists ? 'firestore_stream_event' : 'firestore_query_empty',
        {
          'feature': 'profile',
          'route': 'profile',
          'collection': 'users',
          'documentPath': 'users/{uid}',
          'uid': currentUserId,
          'durationMs': stopwatch.elapsedMilliseconds,
          'traceId': traceId,
        },
      );
      Map<String, dynamic>? fabricatorData;
      Map<String, dynamic>? verificationData;
      try {
        final fabricatorTraceId = '$traceId-fabricator';
        final fabricatorStopwatch = Stopwatch()..start();
        FabricatorLogger.info('firestore_query_start', {
          'feature': 'profile',
          'route': 'profile',
          'collection': 'fabricators',
          'documentPath': 'fabricators/{uid}',
          'uid': currentUserId,
          'traceId': fabricatorTraceId,
        });
        final fabricatorSnapshot = await _firestore
            .collection('fabricators')
            .doc(currentUserId)
            .get();
        FabricatorLogger.info(
          fabricatorSnapshot.exists
              ? 'firestore_query_success'
              : 'firestore_query_empty',
          {
            'feature': 'profile',
            'route': 'profile',
            'collection': 'fabricators',
            'documentPath': 'fabricators/{uid}',
            'uid': currentUserId,
            'traceId': fabricatorTraceId,
            'durationMs': fabricatorStopwatch.elapsedMilliseconds,
          },
        );
        fabricatorData = fabricatorSnapshot.data();
        final verificationTraceId = '$traceId-verification';
        final verificationStopwatch = Stopwatch()..start();
        FabricatorLogger.info('firestore_query_start', {
          'feature': 'profile',
          'route': 'profile',
          'collection': 'fabricators_verification',
          'documentPath': 'fabricators_verification/{uid}',
          'uid': currentUserId,
          'traceId': verificationTraceId,
        });
        final verificationSnapshot = await _firestore
            .collection('fabricators_verification')
            .doc(currentUserId)
            .get();
        FabricatorLogger.info(
          verificationSnapshot.exists
              ? 'firestore_query_success'
              : 'firestore_query_empty',
          {
            'feature': 'profile',
            'route': 'profile',
            'collection': 'fabricators_verification',
            'documentPath': 'fabricators_verification/{uid}',
            'uid': currentUserId,
            'traceId': verificationTraceId,
            'durationMs': verificationStopwatch.elapsedMilliseconds,
          },
        );
        verificationData = verificationSnapshot.data();
      } on FirebaseException catch (error) {
        FabricatorLogger.error('firestore_query_error', {
          'feature': 'profile',
          'route': 'profile',
          'collection': 'profile_supporting_docs',
          'documentPath': 'fabricators/{uid}, fabricators_verification/{uid}',
          'uid': currentUserId,
          'traceId': traceId,
          'errorCode': error.code,
        });
        fabricatorData = null;
        verificationData = null;
      }

      final profile = _composeProfile(
        userId: currentUserId,
        authUser: authUser,
        userData: snapshot.data(),
        fabricatorData: fabricatorData,
        verificationData: verificationData,
      );
      await _syncPublicProfileFromCurrentState(
        uid: currentUserId,
        profile: profile,
        userData: snapshot.data(),
      );

      yield profile;
    }
  }

  Future<void> updateCurrentProfile(UpdateFabricatorProfileInput input) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Sign in again to save changes.',
      );
    }

    await user.reload();
    var activeUser = _auth.currentUser ?? user;

    if (input.wantsPasswordChange) {
      final newPassword = input.newPassword.trim();
      if (newPassword.length < 6) {
        throw FirebaseAuthException(
          code: 'weak-password',
          message: 'New password must be at least 6 characters.',
        );
      }
      if (newPassword != input.confirmPassword.trim()) {
        throw FirebaseAuthException(
          code: 'password-mismatch',
          message: 'New password and confirmation do not match.',
        );
      }

      final hasPasswordProvider = _hasPasswordProvider(activeUser);
      if (hasPasswordProvider) {
        if (input.currentPassword.isEmpty) {
          throw FirebaseAuthException(
            code: 'missing-current-password',
            message: 'Enter your current password.',
          );
        }
        var email = resolveAuthEmailForPasswordProvider(activeUser);
        email ??= await fetchSyntheticEmailFromUserFirestore(activeUser.uid);
        if (email == null || email.isEmpty) {
          throw FirebaseAuthException(
            code: 'missing-email',
            message: 'Could not verify your account email. Try again later.',
          );
        }
        final credential = EmailAuthProvider.credential(
          email: email,
          password: input.currentPassword,
        );
        await activeUser.reauthenticateWithCredential(credential);
        await activeUser.updatePassword(newPassword);
      } else {
        final tenDigits = await resolveTenDigitPhoneForUser(activeUser);
        if (tenDigits == null || tenDigits.length != 10) {
          throw FirebaseAuthException(
            code: 'missing-phone-number',
            message: 'Add a verified phone number before setting a password.',
          );
        }
        final syntheticEmail = syntheticEmailFromTenDigits(tenDigits);
        if (syntheticEmail.isEmpty) {
          throw FirebaseAuthException(
            code: 'invalid-phone-number',
            message: 'Invalid phone on file. Update your phone and retry.',
          );
        }
        final credential = EmailAuthProvider.credential(
          email: syntheticEmail,
          password: newPassword,
        );
        await activeUser.linkWithCredential(credential);
        await activeUser.reload();
        activeUser = _auth.currentUser ?? activeUser;
      }
    }

    final fullName = input.fullName.trim();
    final email = input.email.trim();
    final about = input.about.trim();
    if (fullName.isNotEmpty) {
      try {
        await activeUser.updateDisplayName(fullName);
      } catch (_) {}
    }

    final phoneNumber = input.phoneNumber.trim();
    final traceId = FabricatorLogger.traceId('profile-update');
    final usersStopwatch = Stopwatch()..start();
    FabricatorLogger.info('firestore_write_start', {
      'feature': 'profile',
      'route': 'edit_profile',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': activeUser.uid,
      'traceId': traceId,
      'phone': phoneNumber,
    });
    final usersPayload = <String, Object?>{
      'fullName': fullName,
      'name': fullName,
      'phoneNumber': phoneNumber,
      'phone': phoneNumber,
      'email': email,
      'about': about,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _firestore
        .collection('users')
        .doc(activeUser.uid)
        .set(usersPayload, SetOptions(merge: true));
    await _upsertPublicFabricatorProfile(
      uid: activeUser.uid,
      fields: <String, Object?>{
        'fullName': fullName,
        'name': fullName,
        'phoneNumber': phoneNumber,
        'phone': phoneNumber,
        'email': email,
        'about': about,
      },
    );
    FabricatorLogger.info('firestore_write_success', {
      'feature': 'profile',
      'route': 'edit_profile',
      'collection': 'users',
      'documentPath': 'users/{uid}',
      'uid': activeUser.uid,
      'durationMs': usersStopwatch.elapsedMilliseconds,
      'traceId': traceId,
    });
  }

  Future<void> updateCurrentProfilePhoto(String localPath) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Sign in again to save changes.',
      );
    }
    final normalizedLocalPath = localPath.trim();
    if (normalizedLocalPath.isEmpty) {
      throw FirebaseException(
        plugin: 'firebase_storage',
        message: 'Choose a profile photo first.',
      );
    }
    final currentUserSnapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();
    final currentUserData = currentUserSnapshot.data();
    final existingProfileImageStoragePath =
        currentUserData?['photoStoragePath']?.toString().trim() ?? '';
    final uploaded = await _uploadProfilePhoto(
      uid: user.uid,
      localPath: normalizedLocalPath,
    );
    final profileImageUrl = uploaded['url'] ?? '';
    final profileImageStoragePath = uploaded['storagePath'] ?? '';
    if (existingProfileImageStoragePath.isNotEmpty &&
        existingProfileImageStoragePath != profileImageStoragePath) {
      await _deleteProfilePhotoIfPresent(existingProfileImageStoragePath);
    }
    try {
      await user.updatePhotoURL(profileImageUrl);
    } catch (_) {}
    final profilePhotoPayload = <String, Object?>{
      'photoUrl': profileImageUrl,
      'profileImageUrl': profileImageUrl,
      'photoStoragePath': profileImageStoragePath,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _firestore
        .collection('users')
        .doc(user.uid)
        .set(profilePhotoPayload, SetOptions(merge: true));
    await _upsertPublicFabricatorProfile(
      uid: user.uid,
      fields: profilePhotoPayload,
    );
  }

  Future<void> removeCurrentProfilePhoto() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Sign in again to save changes.',
      );
    }
    final currentUserSnapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();
    final currentUserData = currentUserSnapshot.data();
    final existingProfileImageStoragePath =
        currentUserData?['photoStoragePath']?.toString().trim() ?? '';
    await _deleteProfilePhotoIfPresent(existingProfileImageStoragePath);
    try {
      await user.updatePhotoURL(null);
    } catch (_) {}
    final removeProfilePhotoPayload = <String, Object?>{
      'photoUrl': FieldValue.delete(),
      'profileImageUrl': FieldValue.delete(),
      'photoStoragePath': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _firestore
        .collection('users')
        .doc(user.uid)
        .set(removeProfilePhotoPayload, SetOptions(merge: true));
    await _upsertPublicFabricatorProfile(
      uid: user.uid,
      fields: removeProfilePhotoPayload,
    );
  }

  Future<void> _upsertPublicFabricatorProfile({
    required String uid,
    required Map<String, Object?> fields,
  }) async {
    final traceId = FabricatorLogger.traceId('public-profile-mirror');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.info('firestore_write_start', {
      'feature': 'profile',
      'route': 'edit_profile',
      'collection': 'fabricators',
      'documentPath': 'fabricators/{uid}',
      'uid': uid,
      'traceId': traceId,
      'mirroredKeys': fields.keys.toList(),
    });
    try {
      final normalizedFields = Map<String, Object?>.from(fields);
      final name = _firstNonEmpty(
        normalizedFields['fullName'],
        normalizedFields['name'],
      );
      final existingSnapshot = await _firestore
          .collection('fabricators')
          .doc(uid)
          .get();
      final existingData = existingSnapshot.data();
      final slug = _resolvePublicSlug(
        uid: uid,
        explicitSlug: existingData?['slug'],
        fullName: name,
      );
      final payload = <String, Object?>{
        'uid': uid,
        'source': 'fabricator_app',
        'slug': slug,
        'shareUrl': '$_publicProfileBaseUrl/$slug',
        'publicProfileEnabled': true,
        ...normalizedFields,
      };
      FabricatorLogger.info('firestore_write_prepare', {
        'feature': 'profile',
        'route': 'edit_profile',
        'collection': 'fabricators',
        'documentPath': 'fabricators/{uid}',
        'uid': uid,
        'traceId': traceId,
        'resolvedSlug': slug,
        'resolvedKeys': payload.keys.toList(),
        'existingKeys': existingData?.keys.toList() ?? const <String>[],
      });
      await _firestore
          .collection('fabricators')
          .doc(uid)
          .set(payload, SetOptions(merge: true));
      FabricatorLogger.info('firestore_write_success', {
        'feature': 'profile',
        'route': 'edit_profile',
        'collection': 'fabricators',
        'documentPath': 'fabricators/{uid}',
        'uid': uid,
        'traceId': traceId,
        'durationMs': stopwatch.elapsedMilliseconds,
        'mirroredKeys': fields.keys.toList(),
      });
    } on FirebaseException catch (error) {
      FabricatorLogger.error('firestore_write_error', {
        'feature': 'profile',
        'route': 'edit_profile',
        'collection': 'fabricators',
        'documentPath': 'fabricators/{uid}',
        'uid': uid,
        'traceId': traceId,
        'durationMs': stopwatch.elapsedMilliseconds,
        'errorCode': error.code,
        'mirroredKeys': fields.keys.toList(),
      });
      rethrow;
    }
  }

  Future<void> _syncPublicProfileFromCurrentState({
    required String uid,
    required FabricatorProfileRemoteModel profile,
    required Map<String, dynamic>? userData,
  }) async {
    final publicFields = <String, Object?>{
      'fullName': profile.fullName,
      'name': profile.fullName,
      'phoneNumber': profile.phoneNumber,
      'phone': profile.phoneNumber,
      'email': profile.email,
      'about': profile.about,
      'city': profile.city,
      'businessLocation': profile.city,
      'businessAddress': profile.city,
      'photoUrl': profile.profileImageUrl,
      'profileImageUrl': profile.profileImageUrl,
      'slug': _resolvePublicSlug(
        uid: uid,
        explicitSlug: profile.publicProfileSlug,
        fullName: profile.fullName,
      ),
      'shareUrl':
          '$_publicProfileBaseUrl/${_resolvePublicSlug(uid: uid, explicitSlug: profile.publicProfileSlug, fullName: profile.fullName)}',
      'publicReviewsEnabled': profile.publicReviewsEnabled,
      'publicReviewsDailyCap': profile.publicReviewsDailyCap,
      'publicReviewsDailyReceived': profile.publicReviewsDailyReceived,
      'publicReviewStats': <String, Object?>{
        'averageRating': profile.publicReviewAverageRating,
        'reviewCount': profile.publicReviewCount,
      },
      'homeownerReviewStats': <String, Object?>{
        'averageRating': profile.homeownerReviewAverageRating,
        'reviewCount': profile.homeownerReviewCount,
      },
      if ((userData?['photoStoragePath'] ?? '').toString().trim().isNotEmpty)
        'photoStoragePath': userData!['photoStoragePath'],
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final sanitized = <String, Object?>{};
    for (final entry in publicFields.entries) {
      final value = entry.value;
      if (value is String) {
        final trimmed = value.trim();
        if (trimmed.isNotEmpty) {
          sanitized[entry.key] = trimmed;
        }
      } else if (value != null) {
        sanitized[entry.key] = value;
      }
    }

    if (sanitized.isEmpty) {
      return;
    }

    await _upsertPublicFabricatorProfile(uid: uid, fields: sanitized);
  }

  Future<Map<String, String>> _uploadProfilePhoto({
    required String uid,
    required String localPath,
  }) async {
    final extension = _normalizedImageExtension(localPath);
    final fileName =
        'avatar_${DateTime.now().millisecondsSinceEpoch}$extension';
    final storagePath = 'fabricators/profile_photos/$uid/$fileName';
    final ref = _storage.ref().child(storagePath);
    final metadata = SettableMetadata(
      contentType: _profilePhotoContentTypeForExtension(extension),
    );
    await ref.putFile(File(localPath), metadata);
    final url = await ref.getDownloadURL();
    return <String, String>{'url': url, 'storagePath': storagePath};
  }

  Future<void> _deleteProfilePhotoIfPresent(String storagePath) async {
    final normalizedStoragePath = storagePath.trim();
    if (normalizedStoragePath.isEmpty) {
      return;
    }
    try {
      await _storage.ref().child(normalizedStoragePath).delete();
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') {
        rethrow;
      }
    }
  }

  String _normalizedImageExtension(String path) {
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == path.length - 1) {
      return '.jpg';
    }
    final extension = path.substring(dotIndex).toLowerCase();
    switch (extension) {
      case '.png':
      case '.jpg':
      case '.jpeg':
      case '.webp':
      case '.heic':
      case '.heif':
        return extension;
      default:
        return '.jpg';
    }
  }

  String _profilePhotoContentTypeForExtension(String extension) {
    switch (extension) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.heic':
        return 'image/heic';
      case '.heif':
        return 'image/heif';
      case '.jpeg':
      case '.jpg':
      default:
        return 'image/jpeg';
    }
  }

  Future<void> signOut() async {
    final traceId = FabricatorLogger.traceId('profile-signout');
    final stopwatch = Stopwatch()..start();
    final uid = _auth.currentUser?.uid;
    FabricatorLogger.repositoryWriteStart(
      feature: 'profile',
      route: 'profile',
      operation: 'signOutRemoteAuth',
      uid: uid,
      traceId: traceId,
      fields: {'endpoint': 'FirebaseAuth.signOut'},
    );
    try {
      await _auth.signOut();
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: 'profile',
        operation: 'signOutRemoteAuth',
        uid: uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'endpoint': 'FirebaseAuth.signOut'},
      );
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'profile',
        route: 'profile',
        operation: 'signOutRemoteAuth',
        uid: uid,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
        fields: {'endpoint': 'FirebaseAuth.signOut'},
      );
      rethrow;
    }
  }

  Future<void> requestCurrentAccountDeletion() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Sign in again to continue.',
      );
    }
    final scheduledFor = DateTime.now().add(const Duration(days: 7));
    final traceId = FabricatorLogger.traceId('profile-delete');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.info('firestore_write_start', {
      'feature': 'profile',
      'route': 'profile',
      'collection': 'fabricators',
      'documentPath': 'fabricators/{uid}',
      'uid': user.uid,
      'traceId': traceId,
    });
    await _firestore.collection('fabricators').doc(user.uid).set({
      'accountDeletionRequestedAt': FieldValue.serverTimestamp(),
      'accountDeletionScheduledFor': Timestamp.fromDate(scheduledFor),
      'accountStatus': 'pending_deletion',
    }, SetOptions(merge: true));
    FabricatorLogger.info('firestore_write_success', {
      'feature': 'profile',
      'route': 'profile',
      'collection': 'fabricators',
      'documentPath': 'fabricators/{uid}',
      'uid': user.uid,
      'durationMs': stopwatch.elapsedMilliseconds,
      'traceId': traceId,
    });
  }

  FabricatorProfileRemoteModel _composeProfile({
    required String userId,
    required User? authUser,
    required Map<String, dynamic>? userData,
    required Map<String, dynamic>? fabricatorData,
    required Map<String, dynamic>? verificationData,
  }) {
    final fullName = _firstNonEmpty(
      userData?['fullName'],
      userData?['name'],
      fabricatorData?['fullName'],
      fabricatorData?['name'],
      authUser?.displayName,
    );
    final phoneNumber = _firstNonEmpty(
      userData?['phoneNumber'],
      userData?['phone'],
      fabricatorData?['phoneNumber'],
      fabricatorData?['phone'],
      authUser?.phoneNumber,
    );
    final email = _firstNonEmpty(
      userData?['email'],
      userData?['contactEmail'],
      fabricatorData?['email'],
      fabricatorData?['contactEmail'],
      authUser?.email,
    );
    final about = _firstNonEmpty(
      userData?['about'],
      fabricatorData?['about'],
      fabricatorData?['bio'],
      fabricatorData?['description'],
    );
    final workCategoryCode = _firstNonEmpty(
      fabricatorData?['workCategoryCode'],
      verificationData?['workCategoryCode'],
      userData?['workCategoryCode'],
      fabricatorData?['fabricatedWorkCategoryCode'],
      verificationData?['fabricatedWorkCategoryCode'],
    ).toUpperCase();
    final workCategoryLabel = _firstNonEmpty(
      fabricatorData?['workCategoryLabel'],
      verificationData?['workCategoryLabel'],
      fabricatorData?['fabricatedWorkCategoryLabel'],
      verificationData?['fabricatedWorkCategoryLabel'],
      FabricatorCategoryMap.labelForWorkCategoryCode(workCategoryCode),
    );
    final city = _firstNonEmpty(
      userData?['city'],
      fabricatorData?['city'],
      verificationData?['city'],
      fabricatorData?['businessLocation'],
      verificationData?['businessLocation'],
    );
    final profileImageUrl = _firstNonEmpty(
      userData?['photoUrl'],
      userData?['profileImageUrl'],
      fabricatorData?['photoUrl'],
      fabricatorData?['profileImageUrl'],
      authUser?.photoURL,
    );
    final slug = _resolvePublicSlug(
      uid: userId,
      explicitSlug: fabricatorData?['slug'] ?? userData?['slug'],
      fullName: fullName,
    );
    final publicReviewStats = _reviewStatsMap(
      fabricatorData?['publicReviewStats'] ?? userData?['publicReviewStats'],
    );
    final homeownerReviewStats = _reviewStatsMap(
      fabricatorData?['homeownerReviewStats'] ??
          userData?['homeownerReviewStats'],
    );

    return FabricatorProfileRemoteModel(
      userId: userId,
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      about: about,
      workCategoryCode: workCategoryCode,
      workCategoryLabel: workCategoryLabel,
      city: city,
      profileImageUrl: profileImageUrl,
      hasPasswordProvider: authUser == null
          ? false
          : _hasPasswordProvider(authUser),
      publicProfileSlug: slug,
      publicShareUrl: _firstNonEmpty(
        fabricatorData?['shareUrl'],
        userData?['shareUrl'],
        '$_publicProfileBaseUrl/$slug',
      ),
      publicReviewsEnabled: _boolValue(
        fabricatorData?['publicReviewsEnabled'] ??
            userData?['publicReviewsEnabled'],
        fallback: true,
      ),
      publicReviewsDailyCap: _intValue(
        fabricatorData?['publicReviewsDailyCap'] ??
            userData?['publicReviewsDailyCap'],
      ),
      publicReviewsDailyReceived: _intValue(
        fabricatorData?['publicReviewsDailyReceived'] ??
            userData?['publicReviewsDailyReceived'],
      ),
      publicReviewAverageRating: _doubleValue(
        publicReviewStats['averageRating'],
      ),
      publicReviewCount: _intValue(publicReviewStats['reviewCount']),
      homeownerReviewAverageRating: _doubleValue(
        homeownerReviewStats['averageRating'],
      ),
      homeownerReviewCount: _intValue(homeownerReviewStats['reviewCount']),
    );
  }

  bool _hasPasswordProvider(User user) {
    return user.providerData.any(
      (provider) => provider.providerId == 'password',
    );
  }

  String _firstNonEmpty(
    Object? first, [
    Object? second,
    Object? third,
    Object? fourth,
    Object? fifth,
  ]) {
    for (final candidate in [first, second, third, fourth, fifth]) {
      final value = candidate?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        return value;
      }
    }
    return '';
  }

  String _resolvePublicSlug({
    required String uid,
    Object? explicitSlug,
    String? fullName,
  }) {
    final provided = explicitSlug?.toString().trim().toLowerCase() ?? '';
    if (provided.isNotEmpty) return provided;
    final baseName = (fullName ?? '')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (baseName.isEmpty) return uid;
    final suffix = uid.length <= 6 ? uid : uid.substring(uid.length - 6);
    return '$baseName-$suffix';
  }

  Map<String, Object?> _reviewStatsMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map(
        (key, entryValue) => MapEntry(key.toString(), entryValue),
      );
    }
    return const <String, Object?>{};
  }

  bool _boolValue(Object? value, {required bool fallback}) {
    if (value is bool) return value;
    final normalized = value?.toString().trim().toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
    return fallback;
  }

  int _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _doubleValue(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

import 'dart:async';
import 'dart:io';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/persistence/homeowner_offline_bootstrap.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/auth/data/repositories/homeowner_auth_repository_impl.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile_data.dart';
import 'package:app/features/profile/domain/entities/fabricator_public_past_project.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

abstract class HomeownerProfileRepositoryContract {
  Stream<HomeownerProfileData?> watchCurrentProfile();
  Future<HomeownerProfileData?> fetchCurrentProfile();
  Future<void> updateProfile({
    required String name,
    required String city,
    String? newProfileImageLocalPath,
  });
  Future<void> signOut();
  Future<void> scheduleAccountDeletion();
  Stream<FabricatorProfileData?> watchFabricatorProfile({
    required String vendorId,
    required String fallbackName,
    required String fallbackCompany,
    required String fallbackAvatarUrl,
  });
  Stream<List<FabricatorPublicPastProject>> watchFabricatorPastProjects(
    String vendorId,
  );
}

class HomeownerProfileRepository implements HomeownerProfileRepositoryContract {
  HomeownerProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseStorage? storage,
    HomeownerAuthRepositoryImpl? authenticationRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _storage = storage ?? FirebaseStorage.instance,
       _authenticationRepository =
           authenticationRepository ?? HomeownerAuthRepositoryImpl();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;
  final HomeownerAuthRepositoryImpl _authenticationRepository;

  @override
  Stream<HomeownerProfileData?> watchCurrentProfile() {
    final user = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    if (user == null) {
      HomeownerLogger.repositoryLoadSuccess(
        feature: 'profile',
        route: AppRouter.homeOwnerProfile,
        operation: 'watchCurrentProfile.no_user',
        durationMs: 0,
        traceId: HomeownerLogger.activeTraceId,
      );
      return Stream<HomeownerProfileData?>.value(null);
    }
    HomeownerLogger.repositoryLoadStart(
      feature: 'profile',
      route: AppRouter.homeOwnerProfile,
      operation: 'watchCurrentProfile',
      uid: user.uid,
      traceId: HomeownerLogger.activeTraceId,
    );
    return _firestore.collection('users').doc(user.uid).snapshots().map((doc) {
      final data = doc.data();
      final name = _nameFromSources(user, data);
      final phone = _phoneFromSources(user, data);
      HomeownerLogger.repositoryLoadSuccess(
        feature: 'profile',
        route: AppRouter.homeOwnerProfile,
        operation: 'watchCurrentProfile.stream_event',
        uid: user.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: 0,
        fields: <String, Object?>{
          'hasDocument': data != null,
          'hasName': name.isNotEmpty,
          'hasPhone': phone.isNotEmpty,
        },
      );
      return HomeownerProfileData(
        name: name.isEmpty ? 'User' : name,
        phoneNumber: phone.isEmpty ? '+00 000 0000000' : phone,
        city: _cityFromSources(data),
        photoUrl: _photoUrlFromSources(user, data),
      );
    });
  }

  @override
  Future<HomeownerProfileData?> fetchCurrentProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryLoadStart(
      feature: 'profile',
      route: AppRouter.homeOwnerEditProfile,
      operation: 'fetchCurrentProfile',
      uid: user.uid,
      traceId: HomeownerLogger.activeTraceId,
    );
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data();
      HomeownerLogger.repositoryLoadSuccess(
        feature: 'profile',
        route: AppRouter.homeOwnerEditProfile,
        operation: 'fetchCurrentProfile',
        uid: user.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{'hasDocument': data != null},
      );
      return HomeownerProfileData(
        name: _nameFromSources(user, data),
        phoneNumber: _phoneFromSources(user, data),
        city: _cityFromSources(data),
        photoUrl: _photoUrlFromSources(user, data),
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryLoadError(
        feature: 'profile',
        route: AppRouter.homeOwnerEditProfile,
        operation: 'fetchCurrentProfile',
        uid: user.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
      );
      return HomeownerProfileData(
        name: _nameFromSources(user, null),
        phoneNumber: _phoneFromSources(user, null),
        city: '',
        photoUrl: _photoUrlFromSources(user, null),
      );
    }
  }

  @override
  Future<void> updateProfile({
    required String name,
    required String city,
    String? newProfileImageLocalPath,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in again to save changes.');
    }
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryWriteStart(
      feature: 'profile',
      route: AppRouter.homeOwnerEditProfile,
      operation: 'updateProfile',
      uid: user.uid,
      traceId: HomeownerLogger.activeTraceId,
    );
    try {
      final normalizedCity = city.trim();
      final normalizedLocalImagePath = newProfileImageLocalPath?.trim() ?? '';
      final currentUserSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();
      final currentUserData = currentUserSnapshot.data();
      var profileImageUrl = _photoUrlFromSources(user, currentUserData);
      final existingProfileImageStoragePath =
          currentUserData?['photoStoragePath']?.toString().trim() ?? '';

      if (normalizedLocalImagePath == 'DELETE') {
        profileImageUrl = '';
        if (existingProfileImageStoragePath.isNotEmpty) {
          await _deleteProfilePhotoIfPresent(existingProfileImageStoragePath);
        }
        try {
          await user.updatePhotoURL(null);
        } catch (_) {}
        await _firestore.collection('users').doc(user.uid).set({
          'photoUrl': '',
          'profileImageUrl': '',
          'photoStoragePath': '',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else if (normalizedLocalImagePath.isNotEmpty) {
        final uploaded = await _uploadProfilePhoto(
          uid: user.uid,
          localPath: normalizedLocalImagePath,
        );
        profileImageUrl = uploaded['url'] ?? profileImageUrl;
        final nextStoragePath = uploaded['storagePath'] ?? '';
        if (existingProfileImageStoragePath.isNotEmpty &&
            existingProfileImageStoragePath != nextStoragePath) {
          await _deleteProfilePhotoIfPresent(existingProfileImageStoragePath);
        }
        try {
          await user.updatePhotoURL(profileImageUrl);
        } catch (_) {}
        await _firestore.collection('users').doc(user.uid).set({
          'photoUrl': profileImageUrl,
          'profileImageUrl': profileImageUrl,
          'photoStoragePath': nextStoragePath,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await user.updateDisplayName(name);
      await _firestore.collection('users').doc(user.uid).set({
        'fullName': name,
        'name': name,
        'city': normalizedCity,
        'photoUrl': profileImageUrl,
        'profileImageUrl': profileImageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await HomeownerAuthSessionUseCase.instance.synchronizeWithCurrentUser();
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: AppRouter.homeOwnerEditProfile,
        operation: 'updateProfile',
        uid: user.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'profile',
        route: AppRouter.homeOwnerEditProfile,
        operation: 'updateProfile',
        uid: user.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    final user = _auth.currentUser;
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryWriteStart(
      feature: 'profile',
      route: AppRouter.homeOwnerProfile,
      operation: 'signOut',
      uid: user?.uid,
      traceId: HomeownerLogger.activeTraceId,
    );
    try {
      await _authenticationRepository.signOut();
      if (user?.uid case final uid?) {
        await HomeownerOfflineBootstrap.instance.clearUserScopedData(uid);
      }
      await LocalStorageService.instance.setIsLoggedIn(false);
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: AppRouter.homeOwnerProfile,
        operation: 'signOut',
        uid: user?.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'profile',
        route: AppRouter.homeOwnerProfile,
        operation: 'signOut',
        uid: user?.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<void> scheduleAccountDeletion() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final scheduledFor = DateTime.now().add(const Duration(days: 7));
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryWriteStart(
      feature: 'profile',
      route: AppRouter.homeOwnerProfile,
      operation: 'scheduleAccountDeletion',
      uid: user.uid,
      traceId: HomeownerLogger.activeTraceId,
    );
    try {
      await _firestore.collection('users').doc(user.uid).set({
        'accountDeletionRequestedAt': FieldValue.serverTimestamp(),
        'accountDeletionScheduledFor': Timestamp.fromDate(scheduledFor),
        'accountStatus': 'pending_deletion',
      }, SetOptions(merge: true));
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: AppRouter.homeOwnerProfile,
        operation: 'scheduleAccountDeletion',
        uid: user.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'profile',
        route: AppRouter.homeOwnerProfile,
        operation: 'scheduleAccountDeletion',
        uid: user.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Stream<FabricatorProfileData?> watchFabricatorProfile({
    required String vendorId,
    required String fallbackName,
    required String fallbackCompany,
    required String fallbackAvatarUrl,
    String fallbackBidProjectId = '',
  }) {
    if (vendorId.isEmpty) return Stream<FabricatorProfileData?>.value(null);
    final traceId =
        HomeownerLogger.activeTraceId ?? HomeownerLogger.traceId('fab-profile');
    String avatarSource(Map<String, dynamic>? source) {
      final map = source ?? const <String, dynamic>{};
      if ((map['imageCode'] ?? '').toString().trim().isNotEmpty) {
        return 'imageCode';
      }
      if ((map['imageUrl'] ?? '').toString().trim().isNotEmpty) {
        return 'imageUrl';
      }
      if ((map['photoUrl'] ?? '').toString().trim().isNotEmpty) {
        return 'photoUrl';
      }
      if ((map['photoURL'] ?? '').toString().trim().isNotEmpty) {
        return 'photoURL';
      }
      if ((map['profileImageUrl'] ?? '').toString().trim().isNotEmpty) {
        return 'profileImageUrl';
      }
      if ((map['profileImage'] ?? '').toString().trim().isNotEmpty) {
        return 'profileImage';
      }
      if ((map['avatarUrl'] ?? '').toString().trim().isNotEmpty) {
        return 'avatarUrl';
      }
      if (fallbackAvatarUrl.trim().isNotEmpty) {
        return 'routeFallbackAvatar';
      }
      return 'none';
    }

    String roleSource(Map<String, dynamic>? source) {
      final map = source ?? const <String, dynamic>{};
      if ((map['profession'] ?? '').toString().trim().isNotEmpty) {
        return 'profession';
      }
      if ((map['trade'] ?? '').toString().trim().isNotEmpty) {
        return 'trade';
      }
      if ((map['roleLabel'] ?? '').toString().trim().isNotEmpty) {
        return 'roleLabel';
      }
      if ((map['role'] ?? '').toString().trim().isNotEmpty) {
        return 'role';
      }
      return 'default';
    }

    List<String> dataKeys(Map<String, dynamic>? source) {
      if (source == null) return const <String>[];
      final keys = source.keys.map((key) => key.toString()).toList()..sort();
      return keys;
    }

    FabricatorProfileData buildFallback([
      Map<String, dynamic>? source,
      int? projectCount,
    ]) {
      final map = source ?? const <String, dynamic>{};
      final profile = FabricatorProfileData(
        isVerified: map['publicProfileEnabled'] == true,
        name: _firstNonEmpty([
          map['fullName'],
          map['name'],
          map['displayName'],
          fallbackName,
        ], fallback: 'Fabricator'),
        company: _firstNonEmpty([
          map['companyName'],
          map['businessName'],
          map['vendorCompany'],
          fallbackCompany,
        ]),
        // This route represents a Fabricator public profile. Do not expose
        // legacy profession labels such as "Architect & Designer" here.
        role: 'Fabricator',
        city: _firstNonEmpty([
          map['city'],
          map['businessLocation'],
          map['businessAddress'],
          map['location'],
          map['address'],
        ]),
        phone: '',
        email: '',
        about: _firstNonEmpty(
          [map['bio'], map['about'], map['description']],
          fallback:
              'Professional fabricator available for residential and commercial projects, with a focus on quality finishing and practical site solutions.',
        ),
        avatarUrl: _firstNonEmpty([
          resolveFirestoreImageUri(map),
          map['photoURL'],
          map['profileImageUrl'],
          map['profileImage'],
          map['avatarUrl'],
          fallbackAvatarUrl,
        ]),
        ratingValue: _numFromAny(
          map['rating'] ?? map['ratings'] ?? map['averageRating'],
        ),
        jobsValue: _intFromAny(
          map['completedProjects'] ??
              map['completedJobs'] ??
              map['jobsCompleted'] ??
              map['totalSales'],
        ),
        productsValue:
            projectCount ??
            _intFromAny(
              map['projectsCount'] ??
                  map['pastProjectsCount'] ??
                  map['productsCount'] ??
                  map['totalProducts'] ??
                  map['products'],
            ),
        totalViewsValue: _intFromAny(
          map['totalViews'] ?? map['views'] ?? map['profileViews'],
        ),
        homeownerMessageInitiationEnabled:
            _boolFromAny(map['homeownerMessageInitiationEnabled']) ?? true,
        fabricatorReplyEnabled:
            _boolFromAny(map['fabricatorReplyEnabled']) ?? false,
        subscriptionPublicStatus: _firstNonEmpty([
          map['subscriptionPublicStatus'],
        ]),
        subscriptionPlanLabel: _firstNonEmpty([map['subscriptionPlanLabel']]),
        subscriptionContactAdminRequired:
            _boolFromAny(map['subscriptionContactAdminRequired']) ?? false,
        subscriptionTrialEndsAt: _dateTimeFromAny(
          map['subscriptionTrialEndsAt'],
        ),
        subscriptionCurrentPeriodEndAt: _dateTimeFromAny(
          map['subscriptionCurrentPeriodEndAt'],
        ),
        subscriptionGraceEndsAt: _dateTimeFromAny(
          map['subscriptionGraceEndsAt'],
        ),
      );
      HomeownerLogger.debug(
        'profile_fabricator_resolved_model',
        <String, Object?>{
          'feature': 'profile',
          'route': AppRouter.homeOwnerFabricatorProfile,
          'operation': 'watchFabricatorProfile.buildFallback',
          'uid': vendorId,
          'traceId': traceId,
          'hasSource': source != null,
          'resolvedName': profile.name,
          'resolvedCompany': profile.company,
          'resolvedRole': profile.role,
          'resolvedCity': profile.city,
          'resolvedPhonePresent': profile.phone.trim().isNotEmpty,
          'resolvedEmailPresent': profile.email.trim().isNotEmpty,
          'resolvedAboutPresent': profile.about.trim().isNotEmpty,
          'resolvedAvatarPresent': profile.avatarUrl.trim().isNotEmpty,
          'resolvedProductsValue': profile.productsValue,
          'resolvedRatingValue': profile.ratingValue,
          'resolvedJobsValue': profile.jobsValue,
          'resolvedViewsValue': profile.totalViewsValue,
          'projectCountOverride': projectCount,
          'sourceKeys': dataKeys(source),
        },
      );
      return profile;
    }

    return Stream<FabricatorProfileData?>.multi((controller) {
      HomeownerLogger.repositoryLoadStart(
        feature: 'profile',
        route: AppRouter.homeOwnerFabricatorProfile,
        operation: 'watchFabricatorProfile',
        uid: vendorId,
        traceId: traceId,
        fields: <String, Object?>{
          'documentPath': 'fabricators/$vendorId',
          'fallbackBidProjectId': fallbackBidProjectId.trim(),
          'hasFallbackAvatar': fallbackAvatarUrl.trim().isNotEmpty,
        },
      );
      Map<String, dynamic>? publicProfileData;
      Map<String, dynamic>? bidResponseData;

      void emitCurrentProfile() {
        if (controller.isClosed) {
          return;
        }
        final merged = <String, dynamic>{};
        if (bidResponseData != null) {
          merged.addAll(bidResponseData!);
        }
        if (publicProfileData != null) {
          merged.addAll(publicProfileData!);
        }
        HomeownerLogger.debug(
          'profile_fabricator_emit_current',
          <String, Object?>{
            'feature': 'profile',
            'route': AppRouter.homeOwnerFabricatorProfile,
            'operation': 'watchFabricatorProfile.emitCurrentProfile',
            'uid': vendorId,
            'traceId': traceId,
            'hasPublicProfileData': publicProfileData != null,
            'hasBidResponseData': bidResponseData != null,
            'mergedKeys': dataKeys(merged),
          },
        );
        controller.add(buildFallback(merged, null));
      }

      controller.add(buildFallback(null, null));
      final trimmedBidProjectId = fallbackBidProjectId.trim();
      HomeownerLogger.debug('profile_route_args', <String, Object?>{
        'feature': 'profile',
        'route': AppRouter.homeOwnerFabricatorProfile,
        'operation': 'watchFabricatorProfile.routeArgs',
        'uid': vendorId,
        'traceId': traceId,
        'fallbackName': fallbackName,
        'fallbackCompany': fallbackCompany,
        'fallbackBidProjectId': trimmedBidProjectId,
        'fallbackAvatarSource': fallbackAvatarUrl.trim().isNotEmpty
            ? 'routeArg'
            : 'none',
      });
      HomeownerLogger.debug('firestore_stream_subscribe', <String, Object?>{
        'feature': 'profile',
        'route': AppRouter.homeOwnerFabricatorProfile,
        'operation': 'watchFabricatorProfile.fabricatorDoc',
        'collection': 'fabricators',
        'documentPath': 'fabricators/$vendorId',
        'uid': vendorId,
        'traceId': traceId,
      });
      final fabricatorSubscription = _firestore
          .collection('fabricators')
          .doc(vendorId)
          .snapshots()
          .listen(
            (doc) {
              final data = doc.data();
              HomeownerLogger.repositoryLoadSuccess(
                feature: 'profile',
                route: AppRouter.homeOwnerFabricatorProfile,
                operation: 'watchFabricatorProfile.fabricatorDoc',
                uid: vendorId,
                traceId: traceId,
                durationMs: 0,
                fields: <String, Object?>{
                  'documentPath': 'fabricators/$vendorId',
                  'hasDocument': doc.exists,
                  'hasPhotoUrl': (data?['photoUrl'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty,
                  'hasProfileImageUrl': (data?['profileImageUrl'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty,
                  'hasAbout': (data?['about'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty,
                  'avatarSource': avatarSource(data),
                  'roleSource': roleSource(data),
                  'role': (data?['role'] ?? '').toString().trim(),
                  'roles': _debugList(data?['roles']),
                  'accountStatus': (data?['accountStatus'] ?? '')
                      .toString()
                      .trim(),
                  'verificationStatus': (data?['verificationStatus'] ?? '')
                      .toString()
                      .trim(),
                  'photoStoragePathExists': (data?['photoStoragePath'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty,
                  'keys': dataKeys(data),
                },
              );
              if (!controller.isClosed) {
                publicProfileData = data?['publicProfileEnabled'] == true
                    ? data
                    : null;
                emitCurrentProfile();
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              HomeownerLogger.repositoryLoadError(
                feature: 'profile',
                route: AppRouter.homeOwnerFabricatorProfile,
                operation: 'watchFabricatorProfile.fabricatorDoc',
                uid: vendorId,
                traceId: traceId,
                durationMs: 0,
                error: error,
                stackTrace: stackTrace,
                fields: <String, Object?>{
                  'collection': 'fabricators',
                  'documentPath': 'fabricators/$vendorId',
                },
              );
              if (!controller.isClosed) {
                emitCurrentProfile();
              }
            },
          );
      if (trimmedBidProjectId.isEmpty) {
        controller.onCancel = () async {
          await fabricatorSubscription.cancel();
        };
        return;
      }
      // NOTE(homeowner-profile): bid responses remain the fallback/public-safe
      // source for vendor fields when the latest profile snapshot is still not
      // readable or when routed data arrives before the fabricator doc stream.
      HomeownerLogger.debug('firestore_stream_subscribe', <String, Object?>{
        'feature': 'profile',
        'route': AppRouter.homeOwnerFabricatorProfile,
        'operation': 'watchFabricatorProfile.bidResponse',
        'collection': 'bid_projects',
        'documentPath': 'bid_projects/$trimmedBidProjectId/responses',
        'uid': vendorId,
        'traceId': traceId,
      });
      final bidResponseSubscription = _firestore
          .collection('bid_projects')
          .doc(trimmedBidProjectId)
          .collection('responses')
          .where('vendorId', isEqualTo: vendorId)
          .limit(1)
          .snapshots()
          .listen(
            (snapshot) {
              if (snapshot.docs.isEmpty) {
                HomeownerLogger.debug('firestore_query_empty', <
                  String,
                  Object?
                >{
                  'feature': 'profile',
                  'route': AppRouter.homeOwnerFabricatorProfile,
                  'operation': 'watchFabricatorProfile.bidResponse',
                  'documentPath': 'bid_projects/$trimmedBidProjectId/responses',
                  'uid': vendorId,
                  'traceId': traceId,
                });
                return;
              }
              final data = snapshot.docs.first.data();
              HomeownerLogger.repositoryLoadSuccess(
                feature: 'profile',
                route: AppRouter.homeOwnerFabricatorProfile,
                operation: 'watchFabricatorProfile.bidResponse',
                uid: vendorId,
                traceId: traceId,
                durationMs: 0,
                fields: <String, Object?>{
                  'documentPath':
                      'bid_projects/$trimmedBidProjectId/responses/${snapshot.docs.first.id}',
                  'hasPhotoUrl': (data['photoUrl'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty,
                  'hasProfileImageUrl': (data['profileImageUrl'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty,
                  'avatarSource': avatarSource(data),
                  'role': (data['role'] ?? '').toString().trim(),
                  'roles': _debugList(data['roles']),
                  'keys': dataKeys(data),
                },
              );
              bidResponseData = data;
              emitCurrentProfile();
            },
            onError: (Object error, StackTrace stackTrace) {
              HomeownerLogger.repositoryLoadError(
                feature: 'profile',
                route: AppRouter.homeOwnerFabricatorProfile,
                operation: 'watchFabricatorProfile.bidResponse',
                uid: vendorId,
                traceId: traceId,
                durationMs: 0,
                error: error,
                stackTrace: stackTrace,
                fields: <String, Object?>{
                  'collection': 'bid_projects',
                  'documentPath': 'bid_projects/$trimmedBidProjectId/responses',
                },
              );
            },
          );
      controller.onCancel = () async {
        await fabricatorSubscription.cancel();
        await bidResponseSubscription.cancel();
      };
    });
  }

  @override
  Stream<List<FabricatorPublicPastProject>> watchFabricatorPastProjects(
    String vendorId,
  ) {
    final trimmedVendorId = vendorId.trim();
    if (trimmedVendorId.isEmpty) {
      return Stream<List<FabricatorPublicPastProject>>.value(
        const <FabricatorPublicPastProject>[],
      );
    }
    final traceId =
        HomeownerLogger.activeTraceId ??
        HomeownerLogger.traceId('fab-past-projects');
    HomeownerLogger.repositoryLoadStart(
      feature: 'profile',
      route: AppRouter.homeOwnerFabricatorProfile,
      operation: 'watchFabricatorPastProjects',
      uid: trimmedVendorId,
      traceId: traceId,
      fields: <String, Object?>{
        'documentPath': 'fabricators/$trimmedVendorId/past_projects',
        'queryShape': 'isPublishedOnProfile==true orderBy displayOrder',
      },
    );
    return _firestore
        .collection('fabricators')
        .doc(trimmedVendorId)
        .collection('past_projects')
        .where('isPublishedOnProfile', isEqualTo: true)
        .orderBy('displayOrder')
        .snapshots()
        .map((snapshot) {
          final projects = snapshot.docs
              .map((doc) => _mapFabricatorPastProject(doc))
              .toList(growable: false);
          HomeownerLogger.debug(
            'profile_fabricator_past_projects_snapshot',
            <String, Object?>{
              'feature': 'profile',
              'route': AppRouter.homeOwnerFabricatorProfile,
              'operation': 'watchFabricatorPastProjects.snapshot',
              'uid': trimmedVendorId,
              'traceId': traceId,
              'projectIds': projects
                  .map((project) => project.id)
                  .toList(growable: false),
              'projectTitles': projects
                  .map((project) => project.title)
                  .take(5)
                  .toList(growable: false),
            },
          );
          HomeownerLogger.repositoryLoadSuccess(
            feature: 'profile',
            route: AppRouter.homeOwnerFabricatorProfile,
            operation: 'watchFabricatorPastProjects',
            uid: trimmedVendorId,
            traceId: traceId,
            durationMs: 0,
            fields: <String, Object?>{
              'documentPath': 'fabricators/$trimmedVendorId/past_projects',
              'projectCount': projects.length,
            },
          );
          return projects;
        })
        .handleError((Object error, StackTrace stackTrace) {
          HomeownerLogger.repositoryLoadError(
            feature: 'profile',
            route: AppRouter.homeOwnerFabricatorProfile,
            operation: 'watchFabricatorPastProjects',
            uid: trimmedVendorId,
            traceId: traceId,
            durationMs: 0,
            error: error,
            stackTrace: stackTrace,
            fields: <String, Object?>{
              'documentPath': 'fabricators/$trimmedVendorId/past_projects',
              'queryShape': 'isPublishedOnProfile==true orderBy displayOrder',
              'hint':
                  'If this is permission-denied, confirm firestore.rules is deployed and list access for signed-in users is live.',
            },
          );
        });
  }

  static String _nameFromSources(User? user, Map<String, dynamic>? firestore) {
    if (firestore != null) {
      for (final key in ['fullName', 'name', 'firstName']) {
        final value = firestore[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return user?.displayName?.trim() ?? '';
  }

  static String _phoneFromSources(User? user, Map<String, dynamic>? firestore) {
    if (firestore != null) {
      for (final key in ['phoneE164', 'phoneNumber', 'phone']) {
        final value = firestore[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return user?.phoneNumber?.trim() ?? '';
  }

  static String _cityFromSources(Map<String, dynamic>? firestore) {
    if (firestore != null) {
      for (final key in ['city', 'location', 'address']) {
        final value = firestore[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return '';
  }

  static String _photoUrlFromSources(
    User? user,
    Map<String, dynamic>? firestore,
  ) {
    if (firestore != null) {
      for (final key in [
        'photoUrl',
        'profileImageUrl',
        'photoURL',
        'profileImage',
        'avatarUrl',
      ]) {
        final value = firestore[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return user?.photoURL?.trim() ?? '';
  }

  Future<Map<String, String>> _uploadProfilePhoto({
    required String uid,
    required String localPath,
  }) async {
    final extension = _normalizedImageExtension(localPath);
    final fileName =
        'avatar_${DateTime.now().millisecondsSinceEpoch}$extension';
    final storagePath = 'homeowners/profile_photos/$uid/$fileName';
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
      case '.heif':
        return 'image/heic';
      case '.jpg':
      case '.jpeg':
      default:
        return 'image/jpeg';
    }
  }

  static String _firstNonEmpty(List<dynamic> values, {String fallback = ''}) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    return fallback;
  }

  static List<String> _debugList(dynamic value) {
    if (value is! List) return const <String>[];
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static double _numFromAny(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}') ?? 0;
  }

  static int _intFromAny(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse('${value ?? ''}') ?? 0;
  }

  static bool? _boolFromAny(dynamic value) {
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
    return null;
  }

  static DateTime? _dateTimeFromAny(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }

  static FabricatorPublicPastProject _mapFabricatorPastProject(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final imageUris = _stringListFromAny(data['imageUris']);
    return FabricatorPublicPastProject(
      id: doc.id,
      title: _firstNonEmpty([data['title']], fallback: 'Past Project'),
      summary: _firstNonEmpty([data['summary']]),
      description: _firstNonEmpty([data['description']]),
      locationLabel: _firstNonEmpty([data['locationLabel'], data['location']]),
      startedOn: _firstNonEmpty([data['startedOn']]),
      completedOn: _firstNonEmpty([data['completedOn']]),
      priceLabel: _firstNonEmpty([data['priceLabel']]),
      displayOrder: _intFromAny(data['displayOrder']),
      tags: _stringListFromAny(data['tags']),
      imageUris: imageUris,
    );
  }

  static List<String> _stringListFromAny(dynamic value) {
    if (value is! List) {
      return const <String>[];
    }
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
}

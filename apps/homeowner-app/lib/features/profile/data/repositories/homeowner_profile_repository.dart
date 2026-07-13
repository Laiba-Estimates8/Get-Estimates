import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/persistence/homeowner_offline_bootstrap.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/auth/data/repositories/homeowner_auth_repository_impl.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile_data.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class HomeownerProfileRepositoryContract {
  Stream<HomeownerProfileData?> watchCurrentProfile();
  Future<HomeownerProfileData?> fetchCurrentProfile();
  Future<void> updateProfileName(String name);
  Future<void> signOut();
  Future<void> scheduleAccountDeletion();
  Stream<FabricatorProfileData?> watchFabricatorProfile({
    required String vendorId,
    required String fallbackName,
    required String fallbackCompany,
    required String fallbackAvatarUrl,
  });
}

class HomeownerProfileRepository implements HomeownerProfileRepositoryContract {
  HomeownerProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    HomeownerAuthRepositoryImpl? authenticationRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _authenticationRepository =
           authenticationRepository ?? HomeownerAuthRepositoryImpl();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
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
      );
    }
  }

  @override
  Future<void> updateProfileName(String name) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in again to save changes.');
    }
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryWriteStart(
      feature: 'profile',
      route: AppRouter.homeOwnerEditProfile,
      operation: 'updateProfileName',
      uid: user.uid,
      traceId: HomeownerLogger.activeTraceId,
    );
    try {
      await user.updateDisplayName(name);
      await _firestore.collection('users').doc(user.uid).set({
        'fullName': name,
        'name': name,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: AppRouter.homeOwnerEditProfile,
        operation: 'updateProfileName',
        uid: user.uid,
        traceId: HomeownerLogger.activeTraceId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'profile',
        route: AppRouter.homeOwnerEditProfile,
        operation: 'updateProfileName',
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

    FabricatorProfileData buildFallback([Map<String, dynamic>? source]) {
      final map = source ?? const <String, dynamic>{};
      return FabricatorProfileData(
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
        role: _firstNonEmpty([
          map['profession'],
          map['trade'],
          map['roleLabel'],
        ], fallback: 'Architect & Designer'),
        city: _firstNonEmpty([map['city'], map['location'], map['address']]),
        phone: _firstNonEmpty([map['phoneNumber'], map['phone']]),
        email: _firstNonEmpty([map['email']]),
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
        productsValue: _intFromAny(
          map['productsCount'] ?? map['totalProducts'] ?? map['products'],
        ),
        totalViewsValue: _intFromAny(
          map['totalViews'] ?? map['views'] ?? map['profileViews'],
        ),
      );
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
      controller.add(buildFallback());
      final trimmedBidProjectId = fallbackBidProjectId.trim();
      HomeownerLogger.debug(
        'profile_route_args',
        <String, Object?>{
          'feature': 'profile',
          'route': AppRouter.homeOwnerFabricatorProfile,
          'operation': 'watchFabricatorProfile.routeArgs',
          'uid': vendorId,
          'traceId': traceId,
          'fallbackName': fallbackName,
          'fallbackCompany': fallbackCompany,
          'fallbackBidProjectId': trimmedBidProjectId,
          'fallbackAvatarSource':
              fallbackAvatarUrl.trim().isNotEmpty ? 'routeArg' : 'none',
        },
      );
      unawaited(() async {
        try {
          final userDoc = await _firestore.collection('users').doc(vendorId).get();
          final userData = userDoc.data();
          HomeownerLogger.repositoryLoadSuccess(
            feature: 'profile',
            route: AppRouter.homeOwnerFabricatorProfile,
            operation: 'watchFabricatorProfile.vendorUserDocDiagnostic',
            uid: vendorId,
            traceId: traceId,
            durationMs: 0,
            fields: <String, Object?>{
              'documentPath': 'users/$vendorId',
              'hasDocument': userDoc.exists,
              'hasPhotoUrl':
                  (userData?['photoUrl'] ?? '').toString().trim().isNotEmpty,
              'hasProfileImageUrl': (userData?['profileImageUrl'] ?? '')
                  .toString()
                  .trim()
                  .isNotEmpty,
              'role': (userData?['role'] ?? '').toString().trim(),
              'roles': _debugList(userData?['roles']),
              'keys': dataKeys(userData),
            },
          );
        } catch (error, stackTrace) {
          HomeownerLogger.repositoryLoadError(
            feature: 'profile',
            route: AppRouter.homeOwnerFabricatorProfile,
            operation: 'watchFabricatorProfile.vendorUserDocDiagnostic',
            uid: vendorId,
            traceId: traceId,
            durationMs: 0,
            error: error,
            stackTrace: stackTrace,
            fields: <String, Object?>{
              'documentPath': 'users/$vendorId',
            },
          );
        }
      }());
      HomeownerLogger.debug(
        'firestore_stream_subscribe',
        <String, Object?>{
          'feature': 'profile',
          'route': AppRouter.homeOwnerFabricatorProfile,
          'operation': 'watchFabricatorProfile.fabricatorDoc',
          'collection': 'fabricators',
          'documentPath': 'fabricators/$vendorId',
          'uid': vendorId,
          'traceId': traceId,
        },
      );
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
                  'hasPhotoUrl':
                      (data?['photoUrl'] ?? '').toString().trim().isNotEmpty,
                  'hasProfileImageUrl': (data?['profileImageUrl'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty,
                  'hasAbout':
                      (data?['about'] ?? '').toString().trim().isNotEmpty,
                  'hasPhone':
                      (data?['phone'] ?? data?['phoneNumber'] ?? '')
                          .toString()
                          .trim()
                          .isNotEmpty,
                  'avatarSource': avatarSource(data),
                  'roleSource': roleSource(data),
                  'role': (data?['role'] ?? '').toString().trim(),
                  'roles': _debugList(data?['roles']),
                  'accountStatus':
                      (data?['accountStatus'] ?? '').toString().trim(),
                  'verificationStatus':
                      (data?['verificationStatus'] ?? '').toString().trim(),
                  'photoStoragePathExists':
                      (data?['photoStoragePath'] ?? '')
                          .toString()
                          .trim()
                          .isNotEmpty,
                  'keys': dataKeys(data),
                },
              );
              if (!controller.isClosed) {
                controller.add(buildFallback(data));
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
                controller.add(buildFallback());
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
      HomeownerLogger.debug(
        'firestore_stream_subscribe',
        <String, Object?>{
          'feature': 'profile',
          'route': AppRouter.homeOwnerFabricatorProfile,
          'operation': 'watchFabricatorProfile.bidResponse',
          'collection': 'bid_projects',
          'documentPath': 'bid_projects/$trimmedBidProjectId/responses',
          'uid': vendorId,
          'traceId': traceId,
        },
      );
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
                HomeownerLogger.debug(
                  'firestore_query_empty',
                  <String, Object?>{
                    'feature': 'profile',
                    'route': AppRouter.homeOwnerFabricatorProfile,
                    'operation': 'watchFabricatorProfile.bidResponse',
                    'documentPath':
                        'bid_projects/$trimmedBidProjectId/responses',
                    'uid': vendorId,
                    'traceId': traceId,
                  },
                );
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
                  'hasPhotoUrl':
                      (data['photoUrl'] ?? '').toString().trim().isNotEmpty,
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
              controller.add(buildFallback(data));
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
                  'documentPath':
                      'bid_projects/$trimmedBidProjectId/responses',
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
}

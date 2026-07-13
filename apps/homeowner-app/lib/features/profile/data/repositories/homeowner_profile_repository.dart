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
  }) {
    if (vendorId.isEmpty) return Stream<FabricatorProfileData?>.value(null);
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
      controller.add(buildFallback());
      final subscription = _firestore
          .collection('fabricators')
          .doc(vendorId)
          .snapshots()
          .listen(
            (doc) => controller.add(buildFallback(doc.data())),
            onError: (Object error, StackTrace stackTrace) {
              HomeownerLogger.warning(
                'firestore_stream_fallback',
                <String, Object?>{
                  'feature': 'profile',
                  'route': AppRouter.homeOwnerFabricatorProfile,
                  'operation': 'watchFabricatorProfile',
                  'collection': 'fabricators',
                  'documentPath': 'fabricators/$vendorId',
                  'uid': vendorId,
                  'errorType': error.runtimeType.toString(),
                },
                error: error,
                stackTrace: stackTrace,
              );
              controller.add(buildFallback());
            },
          );
      controller.onCancel = subscription.cancel;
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

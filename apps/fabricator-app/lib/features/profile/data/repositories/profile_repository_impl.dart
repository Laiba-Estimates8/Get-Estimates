import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/profile/data/datasources/profile_local_datasource.dart';
import 'package:app/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:app/features/profile/data/mappers/fabricator_profile_mapper.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/update_fabricator_profile_input.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(
    this._remoteDataSource,
    this._localDataSource,
    this._localStorageService,
  );

  final ProfileRemoteDataSource _remoteDataSource;
  final ProfileLocalDataSource _localDataSource;
  final LocalStorageService _localStorageService;

  @override
  Future<Result<FabricatorProfile>> loadProfile({String? userId}) async {
    final traceId = FabricatorLogger.traceId('profile-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryLoadStart(
      feature: 'profile',
      route: 'profile',
      operation: 'loadProfile',
      uid: userId,
      traceId: traceId,
    );
    try {
      if (userId == null) {
        final cached = await _localDataSource.loadCurrentProfile();
        if (cached != null) {
          FabricatorLogger.repositoryLoadSuccess(
            feature: 'profile',
            route: 'profile',
            operation: 'loadProfile',
            uid: userId,
            durationMs: stopwatch.elapsedMilliseconds,
            traceId: traceId,
            fields: {'source': 'local_cache'},
          );
          return Success(cached.toEntity());
        }
      }

      try {
        final cachedRemote = await _remoteDataSource.loadProfile(
          userId: userId,
          source: Source.cache,
        );
        if (userId == null) {
          await _localDataSource.saveCurrentProfile(
            cachedRemote.toLocalModel(),
          );
        }
        FabricatorLogger.repositoryLoadSuccess(
          feature: 'profile',
          route: 'profile',
          operation: 'loadProfile',
          uid: userId,
          durationMs: stopwatch.elapsedMilliseconds,
          traceId: traceId,
          fields: {'source': 'remote_cache'},
        );
        return Success(cachedRemote.toEntity());
      } catch (_) {}

      final remote = await _remoteDataSource.loadProfile(userId: userId);
      if (userId == null) {
        await _localDataSource.saveCurrentProfile(remote.toLocalModel());
      }
      FabricatorLogger.repositoryLoadSuccess(
        feature: 'profile',
        route: 'profile',
        operation: 'loadProfile',
        uid: userId,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        fields: {'source': 'remote'},
      );
      return Success(remote.toEntity());
    } catch (error) {
      FabricatorLogger.repositoryLoadError(
        feature: 'profile',
        route: 'profile',
        operation: 'loadProfile',
        uid: userId,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<Result<FabricatorProfile>> loadPublicProfileBySlug(String slug) async {
    try {
      final remote = await _remoteDataSource.loadPublicProfileBySlug(slug);
      return Success(remote.toEntity());
    } catch (error) {
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Stream<Result<FabricatorProfile>> watchProfile({String? userId}) async* {
    final traceId = FabricatorLogger.traceId('profile-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryLoadStart(
      feature: 'profile',
      route: 'profile',
      operation: 'watchProfile',
      uid: userId,
      traceId: traceId,
    );
    if (userId == null) {
      final cached = await _localDataSource.loadCurrentProfile();
      if (cached != null) {
        FabricatorLogger.repositoryLoadSuccess(
          feature: 'profile',
          route: 'profile',
          operation: 'watchProfile',
          durationMs: stopwatch.elapsedMilliseconds,
          traceId: traceId,
          fields: {'source': 'local_cache'},
        );
        yield Success(cached.toEntity());
      }
    }

    try {
      await for (final profileModel in _remoteDataSource.watchProfile(
        userId: userId,
      )) {
        if (userId == null) {
          await _localDataSource.saveCurrentProfile(
            profileModel.toLocalModel(),
          );
        }
        FabricatorLogger.repositoryLoadSuccess(
          feature: 'profile',
          route: 'profile',
          operation: 'watchProfile',
          uid: userId,
          durationMs: stopwatch.elapsedMilliseconds,
          traceId: traceId,
          fields: {'source': 'remote_stream'},
        );
        yield Success(profileModel.toEntity());
      }
    } catch (error) {
      FabricatorLogger.repositoryLoadError(
        feature: 'profile',
        route: 'profile',
        operation: 'watchProfile',
        uid: userId,
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      yield ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> updateCurrentProfile(
    UpdateFabricatorProfileInput input,
  ) async {
    final traceId = FabricatorLogger.traceId('profile-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryWriteStart(
      feature: 'profile',
      route: 'edit_profile',
      operation: 'updateCurrentProfile',
      traceId: traceId,
      fields: {'phonePresent': input.phoneNumber.trim().isNotEmpty},
    );
    try {
      await _remoteDataSource.updateCurrentProfile(input);
      final refreshed = await _remoteDataSource.loadProfile();
      await _localDataSource.saveCurrentProfile(refreshed.toLocalModel());
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: 'edit_profile',
        operation: 'updateCurrentProfile',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
      );
      return const Success<void>(null);
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'profile',
        route: 'edit_profile',
        operation: 'updateCurrentProfile',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> updateCurrentProfilePhoto(String localPath) async {
    final traceId = FabricatorLogger.traceId('profile-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryWriteStart(
      feature: 'profile',
      route: 'edit_profile',
      operation: 'updateCurrentProfilePhoto',
      traceId: traceId,
    );
    try {
      await _remoteDataSource.updateCurrentProfilePhoto(localPath);
      final refreshed = await _remoteDataSource.loadProfile();
      await _localDataSource.saveCurrentProfile(refreshed.toLocalModel());
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: 'edit_profile',
        operation: 'updateCurrentProfilePhoto',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
      );
      return const Success<void>(null);
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'profile',
        route: 'edit_profile',
        operation: 'updateCurrentProfilePhoto',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> removeCurrentProfilePhoto() async {
    final traceId = FabricatorLogger.traceId('profile-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryWriteStart(
      feature: 'profile',
      route: 'edit_profile',
      operation: 'removeCurrentProfilePhoto',
      traceId: traceId,
    );
    try {
      await _remoteDataSource.removeCurrentProfilePhoto();
      final refreshed = await _remoteDataSource.loadProfile();
      await _localDataSource.saveCurrentProfile(refreshed.toLocalModel());
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: 'edit_profile',
        operation: 'removeCurrentProfilePhoto',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
      );
      return const Success<void>(null);
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'profile',
        route: 'edit_profile',
        operation: 'removeCurrentProfilePhoto',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    final traceId = FabricatorLogger.traceId('profile-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryWriteStart(
      feature: 'profile',
      route: 'profile',
      operation: 'signOut',
      traceId: traceId,
    );
    Object? signOutError;
    StackTrace? signOutStackTrace;
    try {
      await _remoteDataSource.signOut().timeout(const Duration(seconds: 8));
    } catch (error, stackTrace) {
      signOutError = error;
      signOutStackTrace = stackTrace;
    }
    try {
      // Session cleanup must happen even when Firebase sign-out times out. The
      // UID-scoped profile payload remains available for the same account's
      // next offline-first sign-in, but it is no longer the active profile.
      await Future.wait<void>([
        _localStorageService.clearPendingPhoneAuth(),
        _localStorageService.clearPendingFabricatorAuthIntent(),
        _localStorageService.setIsLoggedIn(false),
        _localDataSource.clearActiveProfileReference(),
      ]).timeout(const Duration(seconds: 4));
      if (signOutError != null) {
        Error.throwWithStackTrace(signOutError, signOutStackTrace!);
      }
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: 'profile',
        operation: 'signOut',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
      );
      return const Success<void>(null);
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'profile',
        route: 'profile',
        operation: 'signOut',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> requestCurrentAccountDeletion() async {
    final traceId = FabricatorLogger.traceId('profile-repo');
    final stopwatch = Stopwatch()..start();
    FabricatorLogger.repositoryWriteStart(
      feature: 'profile',
      route: 'profile',
      operation: 'requestCurrentAccountDeletion',
      traceId: traceId,
    );
    final accountUid = _localDataSource.currentUserId;
    var deletionRequested = false;
    try {
      await _remoteDataSource.requestCurrentAccountDeletion();
      deletionRequested = true;
      await _remoteDataSource.signOut();
      FabricatorLogger.repositoryWriteSuccess(
        feature: 'profile',
        route: 'profile',
        operation: 'requestCurrentAccountDeletion',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
      );
      return const Success<void>(null);
    } catch (error) {
      FabricatorLogger.repositoryWriteError(
        feature: 'profile',
        route: 'profile',
        operation: 'requestCurrentAccountDeletion',
        durationMs: stopwatch.elapsedMilliseconds,
        traceId: traceId,
        error: error,
      );
      return ResultFailure(_mapFailure(error));
    } finally {
      if (deletionRequested) {
        try {
          await Future.wait<void>([
            _localStorageService.clearPendingPhoneAuth(),
            _localStorageService.clearPendingFabricatorAuthIntent(),
            _localStorageService.setIsLoggedIn(false),
            _localStorageService.setHasAuthenticatedAccount(false),
            _localDataSource.clearDeletedAccountCaches(accountUid),
          ]);
        } catch (_) {
          // The server-side deletion request is authoritative. Local cleanup
          // is best-effort and will be retried by normal guest initialization.
        }
      }
    }
  }

  Failure _mapFailure(Object error) {
    if (error is FirebaseAuthException) {
      return AuthFailure(_mapAuthMessage(error));
    }
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return PersistenceFailure(
          'Profile changes were not authorized. Your entries are still here. Sign in again or contact support, then retry.',
        );
      }
      if (error.code == 'unavailable' || error.code == 'deadline-exceeded') {
        return PersistenceFailure(
          'Unable to confirm your changes. Check your connection and retry.',
        );
      }
      return PersistenceFailure(
        'Could not update your profile. Your entries are still here. Please retry.',
      );
    }
    if (error is TimeoutException) {
      return PersistenceFailure(
        'Unable to confirm your changes. Reconnect and reload your profile before retrying.',
      );
    }
    return UnknownFailure('Something went wrong. Check your connection.');
  }

  String _mapAuthMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'Current password is incorrect.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'requires-recent-login':
        return 'Please sign out, sign in again, then change your password.';
      case 'email-already-in-use':
      case 'credential-already-in-use':
        return 'This phone already has a password account. Sign in with phone or contact support.';
      case 'provider-already-linked':
        return 'A password is already set. Use current password to change it.';
      case 'missing-current-password':
        return 'Enter your current password.';
      case 'password-mismatch':
        return 'New password and confirmation do not match.';
      case 'missing-email':
        return 'Could not verify your account email. Try again later.';
      case 'missing-phone-number':
        return 'Add a verified phone number before setting a password.';
      case 'invalid-phone-number':
        return 'Invalid phone on file. Update your phone and retry.';
      case 'user-not-found':
        return error.message ?? 'Sign in again to continue.';
      default:
        return error.message ?? 'Could not update profile. Try again.';
    }
  }
}

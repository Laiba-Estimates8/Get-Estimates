import 'dart:async';

import 'package:app/core/errors/failures.dart';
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
    try {
      if (userId == null) {
        final cached = await _localDataSource.loadCurrentProfile();
        if (cached != null) {
          return Success(cached.toEntity());
        }
      }

      try {
        final cachedRemote = await _remoteDataSource.loadProfile(
          userId: userId,
          source: Source.cache,
        );
        if (userId == null) {
          await _localDataSource.saveCurrentProfile(cachedRemote.toLocalModel());
        }
        return Success(cachedRemote.toEntity());
      } catch (_) {}

      final remote = await _remoteDataSource.loadProfile(userId: userId);
      if (userId == null) {
        await _localDataSource.saveCurrentProfile(remote.toLocalModel());
      }
      return Success(remote.toEntity());
    } catch (error) {
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Stream<Result<FabricatorProfile>> watchProfile({String? userId}) async* {
    if (userId == null) {
      final cached = await _localDataSource.loadCurrentProfile();
      if (cached != null) {
        yield Success(cached.toEntity());
      }
    }

    try {
      await for (final profileModel
          in _remoteDataSource.watchProfile(userId: userId)) {
        if (userId == null) {
          await _localDataSource.saveCurrentProfile(profileModel.toLocalModel());
        }
        yield Success(profileModel.toEntity());
      }
    } catch (error) {
      yield ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> updateCurrentProfile(
    UpdateFabricatorProfileInput input,
  ) async {
    try {
      await _remoteDataSource.updateCurrentProfile(input);
      final refreshed = await _remoteDataSource.loadProfile();
      await _localDataSource.saveCurrentProfile(refreshed.toLocalModel());
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _remoteDataSource.signOut();
      await _localStorageService.setIsLoggedIn(false);
      await _localDataSource.clearCurrentProfile();
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> requestCurrentAccountDeletion() async {
    try {
      await _remoteDataSource.requestCurrentAccountDeletion();
      await _remoteDataSource.signOut();
      await _localStorageService.setIsLoggedIn(false);
      await _localDataSource.clearCurrentProfile();
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure(_mapFailure(error));
    }
  }

  Failure _mapFailure(Object error) {
    if (error is FirebaseAuthException) {
      return AuthFailure(_mapAuthMessage(error));
    }
    if (error is FirebaseException) {
      return PersistenceFailure(
        error.message ?? 'Something went wrong. Check your connection.',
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

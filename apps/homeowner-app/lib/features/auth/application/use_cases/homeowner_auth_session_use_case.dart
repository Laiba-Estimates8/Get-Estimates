import 'dart:async';

import 'package:app/shared/models/homeowner_auth_access.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/data/repositories/homeowner_auth_repository_impl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeownerAuthSessionUseCase {
  HomeownerAuthSessionUseCase._() {
    _authRepository.authStateChanges.listen((_) {
      unawaited(synchronizeWithCurrentUser());
    });
    unawaited(synchronizeWithCurrentUser());
  }

  static final HomeownerAuthSessionUseCase instance =
      HomeownerAuthSessionUseCase._();

  final HomeownerAuthRepositoryImpl _authRepository =
      HomeownerAuthRepositoryImpl();
  final LocalStorageService _storage = LocalStorageService.instance;
  final StreamController<User?> _authenticatedUserController =
      StreamController<User?>.broadcast();

  bool get hasCompletedResolverAuth =>
      _storage.hasCompletedHomeownerAuthSession;

  bool get isAuthenticated =>
      hasCompletedResolverAuth && _authRepository.currentUser != null;

  User? get authenticatedUser =>
      isAuthenticated ? _authRepository.currentUser : null;

  Stream<User?> get authenticatedUserChanges =>
      _authenticatedUserController.stream;

  HomeownerAuthAccessState currentAccessState({
    dynamic pendingPhoneAuth,
    dynamic currentUser,
  }) {
    final resolvedPending = pendingPhoneAuth ?? _storage.getPendingPhoneAuth();
    if (resolvedPending != null) {
      return HomeownerAuthAccessState.pendingOtp;
    }

    final resolvedUser = currentUser ?? _authRepository.currentUser;
    if (hasCompletedResolverAuth && resolvedUser != null) {
      return HomeownerAuthAccessState.authenticated;
    }

    return HomeownerAuthAccessState.guest;
  }

  Future<void> savePendingHomeownerAuthIntent(HomeownerAuthIntent intent) {
    return _storage.savePendingHomeownerAuthIntent(intent);
  }

  Future<void> clearPendingHomeownerAuthIntent() {
    return _storage.clearPendingHomeownerAuthIntent();
  }

  Future<HomeownerAuthIntent?> takePendingHomeownerAuthIntent() async {
    final intent = _storage.getPendingHomeownerAuthIntent();
    await _storage.clearPendingHomeownerAuthIntent();
    return intent;
  }

  Future<void> markResolverAuthenticated() async {
    await _storage.setHasCompletedHomeownerAuthSession(true);
    await _storage.setIsLoggedIn(true);
    _emitAuthenticatedUser();
  }

  Future<void> clearResolverAuthenticated() async {
    await _storage.setHasCompletedHomeownerAuthSession(false);
    await _storage.setIsLoggedIn(false);
    _emitAuthenticatedUser();
  }

  Future<void> synchronizeWithCurrentUser() async {
    final currentUser = _authRepository.currentUser;
    if (currentUser == null && hasCompletedResolverAuth) {
      await _storage.setHasCompletedHomeownerAuthSession(false);
      await _storage.setIsLoggedIn(false);
    }
    _emitAuthenticatedUser();
  }

  void _emitAuthenticatedUser() {
    if (_authenticatedUserController.isClosed) return;
    _authenticatedUserController.add(authenticatedUser);
  }
}

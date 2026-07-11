import 'dart:async';

import 'package:app/core/persistence/storage/homeowner_hive_storage.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class HomeownerOwnerScopeResolver {
  HomeownerOwnerScopeResolver({
    required this._hiveStorage,
    FirebaseAuth? auth,
  }) : _auth = auth ?? FirebaseAuth.instance;

  final HomeownerHiveStorage _hiveStorage;
  final FirebaseAuth _auth;
  final ValueNotifier<HomeownerOwnerScope?> currentScopeNotifier =
      ValueNotifier<HomeownerOwnerScope?>(null);

  StreamSubscription<User?>? _authSubscription;
  Future<void>? _initializing;

  Future<void> ensureInitialized() {
    _initializing ??= _initialize();
    return _initializing!;
  }

  HomeownerOwnerScope get currentScope {
    final scope = currentScopeNotifier.value;
    if (scope == null) {
      throw StateError(
        'HomeownerOwnerScopeResolver.ensureInitialized() must complete first.',
      );
    }
    return scope;
  }

  Future<HomeownerOwnerScope> resolveCurrentScope() async {
    await ensureInitialized();
    return currentScope;
  }

  Future<void> _initialize() async {
    await _refreshCurrentScope(_auth.currentUser);
    _authSubscription = _auth.authStateChanges().listen((user) {
      unawaited(_refreshCurrentScope(user));
    });
  }

  Future<void> _refreshCurrentScope(User? user) async {
    if (user != null) {
      currentScopeNotifier.value = HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.user,
        id: user.uid,
      );
      return;
    }

    final guestScopeId = await _hiveStorage.ensureGuestScopeId();
    currentScopeNotifier.value = HomeownerOwnerScope(
      type: HomeownerOwnerScopeType.guest,
      id: guestScopeId,
    );
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    currentScopeNotifier.dispose();
  }
}

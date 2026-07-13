import 'dart:async';

import 'package:app/features/shell/data/models/fabricator_shell_remote_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ShellRemoteDataSource {
  ShellRemoteDataSource(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<FabricatorShellRemoteModel> watchShellSnapshot() {
    late final StreamController<FabricatorShellRemoteModel> controller;
    StreamSubscription<User?>? authSubscription;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
    profileSubscription;

    void emitSignedOut() {
      if (!controller.isClosed) {
        controller.add(
          const FabricatorShellRemoteModel(
            currentUserId: '',
            displayName: 'User',
            profileImageUrl: '',
          ),
        );
      }
    }

    void listenToProfile(User user) {
      profileSubscription?.cancel();
      final authDisplayName = user.displayName?.trim() ?? '';
      if (!controller.isClosed) {
        controller.add(
          FabricatorShellRemoteModel(
            currentUserId: user.uid,
            displayName: authDisplayName.isEmpty ? 'User' : authDisplayName,
            profileImageUrl: user.photoURL?.trim() ?? '',
          ),
        );
      }
      profileSubscription = _firestore
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .listen((snapshot) {
            final data = snapshot.data();
            final displayName = _firstNonEmpty(
              data?['fullName'],
              data?['name'],
              data?['firstName'],
              authDisplayName,
            ).ifEmpty('User');
            final profileImageUrl = _firstNonEmpty(
              data?['photoUrl'],
              data?['profileImageUrl'],
              user.photoURL,
            );
            if (!controller.isClosed) {
              controller.add(
                FabricatorShellRemoteModel(
                  currentUserId: user.uid,
                  displayName: displayName,
                  profileImageUrl: profileImageUrl,
                ),
              );
            }
          }, onError: controller.addError);
    }

    controller = StreamController<FabricatorShellRemoteModel>.broadcast(
      onListen: () {
        authSubscription = _auth.authStateChanges().listen((user) {
          if (user == null) {
            profileSubscription?.cancel();
            profileSubscription = null;
            emitSignedOut();
            return;
          }
          listenToProfile(user);
        }, onError: controller.addError);
      },
      onCancel: () async {
        await authSubscription?.cancel();
        await profileSubscription?.cancel();
      },
    );

    return controller.stream;
  }

  String _firstNonEmpty(
    Object? first, [
    Object? second,
    Object? third,
    Object? fourth,
  ]) {
    for (final candidate in [first, second, third, fourth]) {
      final value = candidate?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        return value;
      }
    }
    return '';
  }
}

extension _ShellStringFallback on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

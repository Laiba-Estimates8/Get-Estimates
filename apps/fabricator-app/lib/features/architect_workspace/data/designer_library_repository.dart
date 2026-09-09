import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../domain/designer_library.dart';

class FirestoreDesignerLibraryRepository implements DesignerLibraryRepository {
  FirestoreDesignerLibraryRepository(this.auth, this.firestore, this.storage);
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;

  @override
  Future<void> deleteDraft(String documentId) async {
    final uid = auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in before deleting a design.');
    void checkSession() {
      if (auth.currentUser?.uid != uid) {
        throw StateError('The account changed. Sign in and retry.');
      }
    }

    final reference = firestore.collection('product_drafts').doc(documentId);
    final paths = await firestore.runTransaction<Set<String>>((
      transaction,
    ) async {
      final snapshot = await transaction.get(reference);
      checkSession();
      final data = snapshot.data();
      if (data == null) return {};
      if (data['uid'] != uid ||
          data['type'] != 'architect_design' ||
          ![
            'draft',
            'pending',
            'rejected',
            'submitted',
            'review',
          ].contains(data['status'])) {
        throw StateError('Only your unpublished designs can be deleted.');
      }
      transaction.delete(reference);
      return {
        if (data['assetPath'] is String) data['assetPath'] as String,
        ...(data['assetPaths'] as List? ?? const []).whereType<String>(),
      };
    });
    // Never remove media until the server confirms deletion of the draft.
    for (final path in paths) {
      checkSession();
      if (!path.startsWith('architect_designs/$uid/')) continue;
      try {
        await storage.ref(path).delete();
      } on FirebaseException {
        // A media cleanup failure must not report the committed deletion as failed.
      }
    }
  }

  @override
  Stream<List<DesignerLibraryDocument>?> watchLibrary() {
    late StreamController<List<DesignerLibraryDocument>?> controller;
    StreamSubscription<User?>? authSubscription;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? rowsSubscription;
    var generation = 0;
    controller = StreamController(
      onListen: () {
        authSubscription = auth.authStateChanges().listen((user) async {
          final current = ++generation;
          await rowsSubscription?.cancel();
          if (controller.isClosed || current != generation) return;
          controller.add(user == null ? null : const []);
          if (user == null) return;
          rowsSubscription = firestore
              .collection('product_drafts')
              .where('uid', isEqualTo: user.uid)
              .where('role', isEqualTo: 'architect')
              .where('ownerRole', isEqualTo: 'architect')
              .where('type', isEqualTo: 'architect_design')
              .snapshots()
              .listen(
                (snapshot) {
                  if (current != generation || controller.isClosed) return;
                  controller.add(
                    snapshot.docs.map((doc) {
                        final fields = Map<String, dynamic>.from(doc.data());
                        final timestamp = fields.remove('createdAt');
                        return DesignerLibraryDocument(
                          doc.id,
                          fields,
                          timestamp is Timestamp
                              ? timestamp.toDate()
                              : DateTime.fromMillisecondsSinceEpoch(0),
                        );
                      }).toList()
                      ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
                  );
                },
                onError: (Object error, StackTrace stack) {
                  if (current == generation && !controller.isClosed) {
                    controller.addError(error, stack);
                  }
                },
              );
        }, onError: controller.addError);
      },
      onCancel: () async {
        generation++;
        await authSubscription?.cancel();
        await rowsSubscription?.cancel();
      },
    );
    return controller.stream;
  }
}

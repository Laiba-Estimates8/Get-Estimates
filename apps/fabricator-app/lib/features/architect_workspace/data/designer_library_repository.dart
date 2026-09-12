import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../domain/designer_library.dart';

class FirestoreDesignerLibraryRepository implements DesignerLibraryRepository {
  FirestoreDesignerLibraryRepository(
    this.auth,
    this.firestore,
    this.storage, {
    Future<void> Function(String)? deleteListing,
    Future<void> Function(String)? onPublicationDeleted,
  }) : _deleteListing = deleteListing ?? _remoteDelete,
       _onPublicationDeleted = onPublicationDeleted;
  final Future<void> Function(String) _deleteListing;
  final Future<void> Function(String)? _onPublicationDeleted;
  static Future<void> _remoteDelete(String id) async {
    await FirebaseFunctions.instance
        .httpsCallable('deleteDesignerListing')
        .call({
          'documentId': id.startsWith('legacy:') ? id.substring(7) : id,
          'sourceCollection': id.startsWith('legacy:')
              ? 'drafts'
              : 'product_drafts',
        });
  }

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;

  @override
  Future<void> deleteDraft(String documentId) async {
    final uid = auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in before deleting a design.');
    final legacy = documentId.startsWith('legacy:');
    final document = await firestore
        .collection(legacy ? 'drafts' : 'product_drafts')
        .doc(legacy ? documentId.substring(7) : documentId)
        .get();
    if (auth.currentUser?.uid != uid ||
        document.data()?['uid'] != uid ||
        document.data()?['type'] != 'architect_design') {
      throw StateError('Only the owner can delete this design.');
    }
    await _deleteListing(documentId);
    final source = legacy ? 'drafts' : 'product_drafts';
    final id = legacy ? documentId.substring(7) : documentId;
    final publicationId =
        '${document.data()?['publishedProductId'] ?? 'draft_${source}_$id'}';
    await _onPublicationDeleted?.call(publicationId);
  }

  @override
  Stream<List<DesignerLibraryDocument>?> watchLibrary() {
    late StreamController<List<DesignerLibraryDocument>?> controller;
    StreamSubscription<User?>? authSubscription;
    final rowsSubscriptions =
        <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
    final sources = <String, List<DesignerLibraryDocument>>{};
    var generation = 0;
    controller = StreamController(
      onListen: () {
        authSubscription = auth.authStateChanges().listen((user) async {
          final current = ++generation;
          for (final subscription in rowsSubscriptions) {
            await subscription.cancel();
          }
          rowsSubscriptions.clear();
          sources.clear();
          if (controller.isClosed || current != generation) return;
          controller.add(user == null ? null : const []);
          if (user == null) return;
          for (final source in ['product_drafts', 'drafts']) {
            rowsSubscriptions.add(
              firestore
                  .collection(source)
                  .where('uid', isEqualTo: user.uid)
                  .where('role', isEqualTo: 'architect')
                  .where('ownerRole', isEqualTo: 'architect')
                  .where('type', isEqualTo: 'architect_design')
                  .snapshots()
                  .listen(
                    (snapshot) {
                      if (current != generation || controller.isClosed) return;
                      sources[source] = snapshot.docs.map((doc) {
                        final fields = Map<String, dynamic>.from(doc.data());
                        final timestamp = fields.remove('createdAt');
                        return DesignerLibraryDocument(
                          source == 'drafts' ? 'legacy:${doc.id}' : doc.id,
                          fields,
                          timestamp is Timestamp
                              ? timestamp.toDate()
                              : DateTime.fromMillisecondsSinceEpoch(0),
                        );
                      }).toList();
                      controller.add(
                        sources.values.expand((rows) => rows).toList()
                          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
                      );
                    },
                    onError: (Object error, StackTrace stack) {
                      if (current == generation && !controller.isClosed) {
                        controller.addError(error, stack);
                      }
                    },
                  ),
            );
          }
        }, onError: controller.addError);
      },
      onCancel: () async {
        generation++;
        await authSubscription?.cancel();
        for (final subscription in rowsSubscriptions) {
          await subscription.cancel();
        }
      },
    );
    return controller.stream;
  }
}

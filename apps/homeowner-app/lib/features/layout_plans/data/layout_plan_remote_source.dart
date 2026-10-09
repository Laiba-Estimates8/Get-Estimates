import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../domain/layout_plan.dart';

class LayoutPlanRemoteSource {
  LayoutPlanRemoteSource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseStorage? storage,
    FirebaseFunctions? functions,
  }) : db = firestore ?? FirebaseFirestore.instance,
       auth = auth ?? FirebaseAuth.instance,
       storage = storage ?? FirebaseStorage.instance,
       functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFirestore db;
  final FirebaseAuth auth;
  final FirebaseStorage storage;
  final FirebaseFunctions functions;
  String? get uid =>
      auth.currentUser?.isAnonymous == false ? auth.currentUser?.uid : null;
  Stream<String?> get ownerChanges => auth
      .authStateChanges()
      .map((u) => u?.isAnonymous == false ? u?.uid : null)
      .distinct();
  CollectionReference<Map<String, dynamic>> get requests =>
      db.collection('layout_plan_requests');
  String newId() => requests.doc().id;
  void checkOwner(String owner) {
    if (owner != uid) {
      throw StateError('Your account changed. Reopen layout planning.');
    }
  }

  Future<String> submit(String owner, LayoutDraft draft) async {
    checkOwner(owner);
    final ref = requests.doc(draft.id);
    // Recover safely after a lost acknowledgement without resubmitting uploads.
    final existing = await ref.get(const GetOptions(source: Source.server));
    if (existing.exists) {
      if (existing.data()?['ownerUid'] != owner) {
        throw StateError('Request owner mismatch.');
      }
      return ref.id;
    }
    final paths = <String>[];
    for (final image in draft.references) {
      checkOwner(owner);
      final path = 'layout_plans/$owner/${draft.id}/references/${image.name}';
      final object = storage.ref(path);
      try {
        await object.getMetadata();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') rethrow;
        final bytes = await File(image.localPath).readAsBytes();
        await object.putData(
          bytes,
          SettableMetadata(
            contentType: image.name.endsWith('.png')
                ? 'image/png'
                : 'image/jpeg',
          ),
        );
      }
      paths.add(path);
    }
    checkOwner(owner);
    await db.runTransaction((transaction) async {
      checkOwner(owner);
      final current = await transaction.get(ref);
      if (current.exists) {
        if (current.data()?['ownerUid'] != owner) {
          throw StateError('Request owner mismatch.');
        }
        return;
      }
      transaction.set(ref, {
        'ownerUid': owner,
        'brief': draft.brief.toPayload(),
        'references': paths,
        'status': 'submitted',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'latestVersionId': '',
        'responseNote': '',
        'respondedVersionId': '',
      });
    });
    return ref.id;
  }

  Future<void> generateConcept(String owner, String requestId) async {
    checkOwner(owner);
    await functions.httpsCallable('generateHomeownerLayoutConcept').call({
      'requestId': requestId,
    });
    checkOwner(owner);
  }

  Stream<List<LayoutPlanRequest>> watch(String owner) => requests
      .where('ownerUid', isEqualTo: owner)
      .snapshots(includeMetadataChanges: true)
      .map((snapshot) {
        checkOwner(owner);
        final rows = snapshot.docs.map((doc) {
          final data = doc.data();
          final brief = Map<String, dynamic>.from(data['brief'] as Map? ?? {});
          return LayoutPlanRequest(
            id: doc.id,
            brief: LayoutBrief(
              brief.map((key, value) => MapEntry(key, value.toString())),
            ),
            status: data['status'] as String? ?? 'submitted',
            createdAt:
                (data['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0),
            latestVersionId: data['latestVersionId'] as String? ?? '',
            staffNote: data['staffNote'] as String? ?? '',
            responseNote: data['responseNote'] as String? ?? '',
            fromCache:
                snapshot.metadata.isFromCache || doc.metadata.hasPendingWrites,
          );
        }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return rows;
      });

  Stream<List<LayoutPlanVersion>> versions(String owner, String id) =>
      requests.doc(id).collection('versions').snapshots().map((snapshot) {
        checkOwner(owner);
        return snapshot.docs.map((doc) {
          final data = doc.data();
          return LayoutPlanVersion(
            id: doc.id,
            title: data['title'] as String? ?? 'Layout concept',
            notes: data['notes'] as String? ?? '',
            pdfPath: data['pdfPath'] as String? ?? '',
            createdAt:
                (data['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0),
          );
        }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });

  Future<void> respond(
    String owner,
    LayoutPlanRequest request,
    bool accept,
    String note,
  ) async {
    checkOwner(owner);
    final ref = requests.doc(request.id);
    await db.runTransaction((transaction) async {
      checkOwner(owner);
      final data = (await transaction.get(ref)).data();
      if (data?['ownerUid'] != owner ||
          data?['status'] != 'delivered' ||
          data?['latestVersionId'] != request.latestVersionId) {
        throw StateError(
          'This plan has changed. Refresh and review the latest version.',
        );
      }
      final status = accept ? 'completed' : 'revision_requested';
      transaction.set(
        ref.collection('responses').doc(request.latestVersionId),
        {
          'status': status,
          'note': note,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
      transaction.update(ref, {
        'status': status,
        'responseNote': note,
        'respondedVersionId': request.latestVersionId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<Uint8List> pdf(String owner, String path) async {
    checkOwner(owner);
    if (!path.startsWith('layout_plans/$owner/') ||
        !path.contains('/deliveries/') ||
        !path.endsWith('.pdf')) {
      throw const FormatException('Invalid plan file.');
    }
    final bytes = await storage.ref(path).getData(20 * 1024 * 1024);
    checkOwner(owner);
    if (bytes == null ||
        bytes.length < 5 ||
        String.fromCharCodes(bytes.take(5)) != '%PDF-') {
      throw const FormatException('The plan file could not be opened.');
    }
    return bytes;
  }
}

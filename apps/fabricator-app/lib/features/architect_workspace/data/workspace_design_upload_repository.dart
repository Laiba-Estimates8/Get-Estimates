import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'design_submission_journal.dart';
import '../domain/design_upload.dart';
import 'architect_workspace_store.dart';

class WorkspaceDesignUploadRepository implements DesignUploadRepository {
  const WorkspaceDesignUploadRepository();
  @override
  Future<void> submit(DesignUploadDraft draft) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sign in before uploading.');
    final journal = DesignSubmissionJournal(
      await SharedPreferences.getInstance(),
    );
    final fingerprint = jsonEncode([
      draft.title,
      draft.description,
      draft.descriptionHtml,
      draft.categoryId,
      draft.subcategoryId,
      draft.paths,
      draft.categoryTags,
      draft.keywords,
    ]);
    final submissionId = draft.documentId == null
        ? await journal.reserve(
            uid,
            fingerprint,
            () => FirebaseFirestore.instance
                .collection('product_drafts')
                .doc()
                .id,
          )
        : null;
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('The account changed. Sign in and retry.');
    }
    await ArchitectWorkspaceStore.instance.saveDesignSet(
      documentId: draft.documentId,
      submissionId: submissionId,
      files: draft.paths.map((path) => XFile(path)).toList(),
      title: draft.title,
      categoryId: draft.categoryId,
      subcategoryId: draft.subcategoryId,
      description: draft.description,
      descriptionHtml: draft.descriptionHtml,
      tags: draft.keywords,
      categoryTags: draft.categoryTags,
      features: const [],
    );
    // Local journal cleanup must not turn a confirmed cloud commit into failure.
    if (submissionId != null) {
      try {
        await journal.complete(uid, fingerprint);
      } catch (_) {}
    }
  }
}

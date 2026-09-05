import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:app/core/sync/fabricator_operation_outbox.dart';
import 'package:app/core/sync/pending_fabricator_operation.dart';
import '../domain/project_uploads.dart';
import 'architect_workspace_store.dart';

typedef UploadProjectAsset =
    Future<String> Function(
      String uid,
      String id,
      int index,
      String path,
      void Function() checkSession,
    );
typedef CommitProjectUpload =
    Future<void> Function(
      String uid,
      Map<String, dynamic> project,
      Map<String, dynamic>? base,
      String id,
      void Function() checkSession,
    );

class ProjectUploadRepository implements ProjectUploadsRepository {
  ProjectUploadRepository({
    required this.outbox,
    required this.currentUid,
    required Stream<String?> sessions,
    required this.readWorkspace,
    required this.uploadAsset,
    required this.commit,
    required this.isCommitted,
    this.onCompleted,
  }) {
    outbox.operations.addListener(_publish);
    _register();
    _sessions = sessions.listen((_) {
      _generation++;
      _publish();
      _register();
    });
  }

  static const operationType = 'designer_project_upload_v1';
  static ProjectUploadRepository? _instance;
  static ProjectUploadRepository get instance =>
      _instance ??= ProjectUploadRepository(
        outbox: FabricatorOperationOutbox.instance,
        currentUid: () => FirebaseAuth.instance.currentUser?.uid,
        sessions: FirebaseAuth.instance.authStateChanges().map((u) => u?.uid),
        readWorkspace: (uid) async {
          final snapshot = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get(const GetOptions(source: Source.server));
          return Map<String, dynamic>.from(
            (snapshot.data()?['architectWorkspace'] as Map?) ?? {},
          );
        },
        uploadAsset: _upload,
        commit: _commit,
        onCompleted: () => ArchitectWorkspaceStore.instance.refreshAfterProjectUpload(),
        isCommitted: (uid, id) async =>
            (await FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .collection('designerProjectUploadReceipts')
                    .doc(id)
                    .get(const GetOptions(source: Source.server)))
                .exists,
      );

  final FabricatorOperationOutbox outbox;
  final String? Function() currentUid;
  final Future<Map<String, dynamic>> Function(String uid) readWorkspace;
  final UploadProjectAsset uploadAsset;
  final CommitProjectUpload commit;
  final Future<bool> Function(String uid, String id) isCommitted;
  Future<void> Function()? onCompleted;
  late final StreamSubscription<String?> _sessions;
  final _changes = StreamController<List<PendingProjectUpload>>.broadcast(
    sync: true,
  );
  final Map<String, Future<void>> _staging = {};
  int _generation = 0;

  void _register() => outbox.registerHandler(
    operationType,
    _process,
    canRun: (operation) =>
        currentUid() != null && operation.payload['uid'] == currentUid(),
  );

  List<PendingFabricatorOperation> get _mine => outbox.operations.value
      .where(
        (op) =>
            op.type == operationType &&
            currentUid() != null &&
            op.payload['uid'] == currentUid(),
      )
      .toList();

  List<PendingProjectUpload> get _pending => _mine
      .map(
        (op) => PendingProjectUpload(
          id: op.id,
          title:
              (op.payload['project'] as Map)['title'] as String? ?? 'Project',
          status: op.state.name,
          error: op.safeErrorCode,
        ),
      )
      .toList();

  void _publish() => _changes.add(_pending);

  @override
  Stream<List<PendingProjectUpload>> watch() => Stream.multi((controller) {
    final subscription = _changes.stream.listen(
      controller.add,
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.add(_pending);
    controller.onCancel = subscription.cancel;
  });

  void Function() _session(String uid) {
    final generation = _generation;
    return () {
      if (currentUid() != uid || generation != _generation) {
        throw StateError(
          'Session changed. Upload remains queued for its owner.',
        );
      }
    };
  }

  @override
  String captureSession() {
    final uid = currentUid();
    if (uid == null) throw StateError('Sign in before saving.');
    return '$_generation:$uid';
  }

  @override
  Future<void> enqueue(ProjectUploadDraft draft) {
    final uid = currentUid();
    if (uid == null) return Future.error(StateError('Sign in before saving.'));
    if (draft.sessionKey != captureSession()) {
      return Future.error(
        StateError('Session changed. Reopen the project editor.'),
      );
    }
    final encodedUid = base64Url.encode(utf8.encode(uid)).replaceAll('=', '');
    final id =
        'designer_${encodedUid.length}_${encodedUid}_${draft.operationId}';
    final running = _staging[id];
    if (running != null) return running;
    final completer = Completer<void>();
    _staging[id] = completer.future;
    () async {
      try {
        await _stage(uid, id, draft);
        completer.complete();
      } catch (error, stack) {
        completer.completeError(error, stack);
      } finally {
        _staging.remove(id);
      }
    }();
    return completer.future;
  }

  Future<void> _stage(String uid, String id, ProjectUploadDraft draft) async {
    final check = _session(uid);
    // Snapshot editor values before any asynchronous work.
    final project = Map<String, dynamic>.from(
      jsonDecode(jsonEncode(draft.project)) as Map,
    );
    final base = draft.baseProject == null
        ? null
        : Map<String, dynamic>.from(
            jsonDecode(jsonEncode(draft.baseProject)) as Map,
          );
    if ((project['id'] ?? '') == '') project['id'] = id;
    final sources = List<String>.of(draft.assetPaths);
    await outbox.initialize();
    check();
    if (outbox.operations.value.any((op) => op.id == id)) return;
    if ((project['title'] as String? ?? '').trim().isEmpty ||
        (project['description'] as String? ?? '').trim().isEmpty) {
      throw StateError('Add a title and description.');
    }
    final count =
        ((project['assetUrls'] as List?) ?? []).length + sources.length;
    if (count < 1 || count > 8) {
      throw StateError('Select between one and eight visuals.');
    }
    for (final path in sources) {
      final file = File(path);
      if (!await file.exists()) {
        throw StateError('A selected visual is missing.');
      }
      final size = await file.length();
      if (size == 0 || size > 10 * 1024 * 1024) {
        throw StateError('Each visual must be non-empty and at most 10 MB.');
      }
    }
    final paths = await outbox.stageAssets(
      operationId: id,
      sourcePaths: sources,
    );
    // Persist for the captured owner even if auth changed while copying files.
    // Nothing staged is removed on an error or a session switch.
    final operation = PendingFabricatorOperation(
      id: id,
      type: operationType,
      payload: {
        'version': 1,
        'uid': uid,
        'project': project,
        'baseProject': base,
        'assetCount': paths.length,
      },
      stagedAssetPaths: paths,
      attempts: 0,
      nextRetryAt: DateTime.now(),
      state: PendingFabricatorOperationState.pending,
    );
    await outbox.enqueue(operation);
    unawaited(outbox.processDue(type: operationType));
  }

  Future<void> _process(PendingFabricatorOperation op) async {
    final uid = op.payload['uid'] as String;
    final check = _session(uid);
    check();
    if (op.payload['version'] != 1) {
      throw StateError('Unsupported upload version.');
    }
    final committed = await isCommitted(
      uid,
      op.id,
    ).timeout(const Duration(seconds: 20));
    check();
    if (committed) {
      _refreshWorkspace();
      return;
    }
    final project = Map<String, dynamic>.from(op.payload['project'] as Map);
    final base = op.payload['baseProject'] == null
        ? null
        : Map<String, dynamic>.from(op.payload['baseProject'] as Map);
    final workspace = await readWorkspace(
      uid,
    ).timeout(const Duration(seconds: 20));
    check();
    final preview = mergeProjectUpload(
      workspace: workspace,
      project: project,
      baseProject: base,
      operationId: op.id,
    );
    if (preview == null) {
      // Upgrade a marker-only replay to an immutable receipt before cleanup.
      await commit(uid, project, base, op.id, check);
      check();
      _refreshWorkspace();
      return;
    }
    if (op.stagedAssetPaths.length != op.payload['assetCount']) {
      throw StateError('Staged visual manifest is incomplete.');
    }
    // Validate the complete manifest before starting any upload.
    for (final path in op.stagedAssetPaths) {
      final file = File(path);
      if (!await file.exists() || await file.length() == 0) {
        throw StateError(
          'A staged visual is missing. Discard and select the originals again.',
        );
      }
    }
    final urls = List<String>.from((project['assetUrls'] as List?) ?? []);
    for (var i = 0; i < op.stagedAssetPaths.length; i++) {
      check();
      urls.add(await uploadAsset(uid, op.id, i, op.stagedAssetPaths[i], check));
      check();
    }
    await commit(uid, {...project, 'assetUrls': urls}, base, op.id, check);
    check();
    // A cache refresh is best effort; it must not determine remote completion.
    _refreshWorkspace();
  }

  void _refreshWorkspace() {
    // A refresh failure must never turn a committed upload into a failed write.
    unawaited(Future<void>.sync(() async => await onCompleted?.call())
        .catchError((Object _) {}));
  }

  @override
  Future<void> retry(String id) async {
    final op = _mine.where((op) => op.id == id).firstOrNull;
    if (op == null) throw StateError('This upload belongs to another session.');
    await outbox.runNow(op);
  }

  @override
  Future<void> discard(String id) async {
    if (!_mine.any((op) => op.id == id)) {
      throw StateError('This upload belongs to another session.');
    }
    await outbox.discard(id);
  }

  Future<void> dispose() async {
    outbox.operations.removeListener(_publish);
    await _sessions.cancel();
    await _changes.close();
  }

  static Future<String> _upload(
    String uid,
    String id,
    int index,
    String path,
    void Function() check,
  ) async {
    check();
    final ext = path.split('.').last.toLowerCase();
    final type = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      _ => 'image/jpeg',
    };
    final ref = FirebaseStorage.instance.ref(
      'architect_projects/$uid/$id/asset_$index',
    );
    final task = ref.putFile(
      File(path),
      SettableMetadata(
        contentType: type,
        customMetadata: {'ownerUid': uid, 'role': 'architect'},
      ),
    );
    try {
      await task.timeout(const Duration(seconds: 60));
    } on TimeoutException {
      await task.cancel();
      rethrow;
    }
    check();
    return ref.getDownloadURL().timeout(const Duration(seconds: 20));
  }

  static Future<void> _commit(
    String uid,
    Map<String, dynamic> project,
    Map<String, dynamic>? base,
    String id,
    void Function() check,
  ) async {
    check();
    final ref = FirebaseFirestore.instance.collection('users').doc(uid);
    final receipt = ref.collection('designerProjectUploadReceipts').doc(id);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      check();
      final recorded = await transaction.get(receipt);
      check();
      if (recorded.exists) return;
      final snapshot = await transaction.get(ref);
      check();
      final workspace = Map<String, dynamic>.from(
        (snapshot.data()?['architectWorkspace'] as Map?) ?? {},
      );
      final merged = mergeProjectUpload(
        workspace: workspace,
        project: project,
        baseProject: base,
        operationId: id,
      );
      if (merged != null) {
        transaction.update(ref, {
          'architectWorkspace': merged,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(receipt, {
        'operationId': id,
        'projectId': project['id'],
        'ownerUid': uid,
        'committedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}

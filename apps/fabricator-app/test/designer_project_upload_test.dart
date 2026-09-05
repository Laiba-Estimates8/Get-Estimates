import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/core/sync/fabricator_operation_outbox.dart';
import 'package:app/core/sync/pending_fabricator_operation.dart';
import 'package:app/features/architect_workspace/data/project_upload_repository.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/domain/project_uploads.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

Map<String, dynamic> project(String id, {String title = 'House'}) => {
  'id': id,
  'title': title,
  'client': 'Client',
  'description': 'Description',
  'status': 'Planning',
  'assetUrls': <String>[],
};

Future<void> eventually(bool Function() condition) async {
  for (var i = 0; i < 400; i++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail('Condition did not become true');
}

class Harness {
  Harness(this.root);
  final Directory root;
  final sessions = StreamController<String?>.broadcast(sync: true);
  String? uid = 'owner';
  bool online = false;
  int uploads = 0;
  int commits = 0;
  int refreshes = 0;
  bool failCleanup = false;
  Completer<void>? cleanupGate;
  bool cleanupStarted = false;
  Completer<void>? uploadGate;
  final receipts = <String>{};
  Map<String, dynamic> workspace = {
    'revision': 0,
    'profileName': 'Original',
    'projects': <dynamic>[],
  };
  late FabricatorOperationOutbox outbox;
  late ProjectUploadRepository repository;

  Future<void> open() async {
    outbox = FabricatorOperationOutbox.testing(
      boxName: 'designer_test',
      supportDirectory: () async => root,
      cleanupAssets: (op) async {
        cleanupStarted = true;
        await cleanupGate?.future;
        if (failCleanup) {
          failCleanup = false;
          if (op.stagedAssetPaths.isNotEmpty) {
            await File(op.stagedAssetPaths.first).delete();
          }
          throw FileSystemException('Simulated interrupted cleanup');
        }
      },
    );
    await outbox.initialize();
    repository = ProjectUploadRepository(
      outbox: outbox,
      onCompleted: () async { refreshes++; },
      currentUid: () => uid,
      sessions: sessions.stream,
      isCommitted: (uid, id) async {
        if (!online) throw StateError('offline');
        return receipts.contains('$uid/$id');
      },
      readWorkspace: (_) async =>
          jsonDecode(jsonEncode(workspace)) as Map<String, dynamic>,
      uploadAsset: (owner, id, index, path, check) async {
        check();
        expect(owner, 'owner');
        expect(await File(path).readAsBytes(), [1, 2, 3]);
        expect(outbox.operations.value.any((op) => op.id == id), isTrue);
        uploads++;
        await uploadGate?.future;
        check();
        return 'https://assets/$owner/$id/$index';
      },
      commit: (uid, next, base, id, check) async {
        check();
        if (receipts.contains('$uid/$id')) return;
        final merged = mergeProjectUpload(
          workspace: workspace,
          project: next,
          baseProject: base,
          operationId: id,
        );
        if (merged != null) workspace = merged;
        receipts.add('$uid/$id');
        commits++;
      },
    );
  }

  Future<ProjectUploadDraft> draft({
    String id = 'operation',
    Map<String, dynamic>? base,
  }) async {
    final file = File('${root.path}/source_$id.jpg');
    await file.writeAsBytes([1, 2, 3]);
    return ProjectUploadDraft(
      sessionKey: repository.captureSession(),
      operationId: id,
      project: base ?? project(''),
      baseProject: base,
      assetPaths: [file.path],
    );
  }

  Future<void> queued(ProjectUploadDraft draft) async {
    await repository.enqueue(draft);
    await eventually(
      () => outbox.operations.value.any(
        (op) => op.state == PendingFabricatorOperationState.failed,
      ),
    );
  }

  void switchTo(String? value) {
    uid = value;
    sessions.add(value);
  }

  Future<void> restart() async {
    await repository.dispose();
    await outbox.close();
    await open();
  }

  Future<void> close() async {
    await repository.dispose();
    await outbox.close();
    await sessions.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('transaction merge', () {
    test('project entity preserves operation marker across the next edit', () {
      final cloud = {...project('existing'), 'uploadOperationId': 'previous'};
      final base = Map<String, dynamic>.from(
        ArchitectProjectItem.fromJson(cloud).toJson(),
      );
      expect(base, cloud);
      final result = mergeProjectUpload(
        workspace: {
          'projects': [cloud],
          'revision': 1,
        },
        project: {...base, 'title': 'Second edit'},
        baseProject: base,
        operationId: 'second',
      )!;
      expect(
        ((result['projects'] as List).single as Map)['uploadOperationId'],
        'second',
      );
      expect(result['revision'], 2);
    });
    test(
      'preserves other projects and profile fields, increments current revision',
      () {
        final base = project('first');
        final other = project('second', title: 'Other device edit');
        final workspace = {
          'revision': 19,
          'profileName': 'New name',
          'projects': [other, base],
        };
        final result = mergeProjectUpload(
          workspace: workspace,
          project: {...base, 'title': 'Updated'},
          baseProject: base,
          operationId: 'op',
        )!;
        expect(result['revision'], 20);
        expect(result['profileName'], 'New name');
        expect((result['projects'] as List).first, other);
        expect(((result['projects'] as List).last as Map)['title'], 'Updated');
        expect(workspace['revision'], 19);
        expect(base['title'], 'House');
      },
    );

    test('replay does not add a second project or increment revision', () {
      final next = project('new');
      final first = mergeProjectUpload(
        workspace: {},
        project: next,
        baseProject: null,
        operationId: 'op',
      )!;
      expect(
        mergeProjectUpload(
          workspace: first,
          project: next,
          baseProject: null,
          operationId: 'op',
        ),
        isNull,
      );
      expect(first['revision'], 1);
      expect(first['projects'], hasLength(1));
    });

    test(
      'same-project change and deletion conflict instead of overwriting',
      () {
        final base = project('existing');
        for (final projects in [
          <Map<String, dynamic>>[],
          [
            {...base, 'title': 'Cloud change'},
          ],
        ]) {
          expect(
            () => mergeProjectUpload(
              workspace: {'projects': projects},
              project: {...base, 'title': 'Device change'},
              baseProject: base,
              operationId: 'op',
            ),
            throwsA(isA<ProjectUploadConflict>()),
          );
        }
      },
    );

    test('create collision and ambiguous legacy matches conflict', () {
      final base = project('');
      expect(
        () => mergeProjectUpload(
          workspace: {
            'projects': [project('new')],
          },
          project: project('new'),
          baseProject: null,
          operationId: 'op',
        ),
        throwsA(isA<ProjectUploadConflict>()),
      );
      expect(
        () => mergeProjectUpload(
          workspace: {
            'projects': [base, base],
          },
          project: project('new'),
          baseProject: base,
          operationId: 'op',
        ),
        throwsA(isA<ProjectUploadConflict>()),
      );
    });

    test(
      'legacy snapshot is matched by value after reorder and assigned stable ID',
      () {
        final base = project('');
        final raw = {...base}..remove('id');
        final result = mergeProjectUpload(
          workspace: {
            'projects': [project('other'), raw],
          },
          project: project('stable'),
          baseProject: base,
          operationId: 'op',
        )!;
        expect(((result['projects'] as List).last as Map)['id'], 'stable');
      },
    );
  });

  group('durable outbox', () {
    late Directory root;
    late Harness h;
    setUp(() async {
      root = await Directory.systemTemp.createTemp('designer_upload_test_');
      Hive.init(root.path);
      h = Harness(root);
      await h.open();
    });
    tearDown(() async {
      await h.close();
      await root.delete(recursive: true);
    });

    test(
      'discard locks the operation while staged files are being removed',
      () async {
        await h.queued(await h.draft());
        final op = h.outbox.operations.value.single;
        h.online = true;
        h.cleanupGate = Completer<void>();
        final discard = h.repository.discard(op.id);
        await eventually(() => h.cleanupStarted);
        await h.outbox.runNow(op);
        await h.outbox.processDue(type: ProjectUploadRepository.operationType);
        expect(h.uploads, 0);
        h.cleanupGate!.complete();
        await discard;
        expect(h.outbox.operations.value, isEmpty);
        expect(h.commits, 0);
      },
    );

    test(
      'editor opened in another session cannot queue into the new account',
      () async {
        final draft = await h.draft();
        h.switchTo('other');
        await expectLater(h.repository.enqueue(draft), throwsStateError);
        expect(h.outbox.operations.value, isEmpty);
        h.switchTo('owner');
        await expectLater(h.repository.enqueue(draft), throwsStateError);
        expect(h.outbox.operations.value, isEmpty);
      },
    );

    test(
      'eager registration resumes a persisted syncing operation after restart',
      () async {
        final draft = await h.draft();
        final paths = await h.outbox.stageAssets(
          operationId: 'restored',
          sourcePaths: draft.assetPaths,
        );
        await h.outbox.enqueue(
          PendingFabricatorOperation(
            id: 'restored',
            type: ProjectUploadRepository.operationType,
            payload: {
              'version': 1,
              'uid': 'owner',
              'project': project('restored'),
              'baseProject': null,
              'assetCount': 1,
            },
            stagedAssetPaths: paths,
            attempts: 0,
            nextRetryAt: DateTime.now(),
            state: PendingFabricatorOperationState.syncing,
          ),
        );
        await File(draft.assetPaths.single).delete();
        h.online = true;
        await h.restart();
        await eventually(
          () => h.commits == 1 && h.outbox.operations.value.isEmpty,
        );
        expect(h.uploads, 1);
        expect(await File(paths.single).exists(), isFalse);
      },
    );

    test(
      'transaction rechecks a same-project edit made during asset upload',
      () async {
        final base = project('existing');
        h.workspace['projects'] = [base];
        await h.queued(await h.draft(base: base));
        final op = h.outbox.operations.value.single;
        h.online = true;
        h.uploadGate = Completer<void>();
        final retry = h.repository.retry(op.id);
        final failure = expectLater(
          retry,
          throwsA(isA<PendingFabricatorOperationException>()),
        );
        await eventually(() => h.uploads == 1);
        h.workspace['projects'] = [
          {...base, 'title': 'Concurrent edit'},
        ];
        h.uploadGate!.complete();
        await failure;
        expect(h.commits, 0);
        expect(
          h.outbox.operations.value.single.safeErrorCode,
          'ProjectUploadConflict',
        );
        expect(await File(op.stagedAssetPaths.single).exists(), isTrue);
      },
    );

    test('transaction keeps unrelated edits made during upload', () async {
      await h.queued(await h.draft());
      final op = h.outbox.operations.value.single;
      h.online = true;
      h.uploadGate = Completer<void>();
      final retry = h.repository.retry(op.id);
      await eventually(() => h.uploads == 1);
      h.workspace = {
        'projects': [project('other')],
        'revision': 27,
        'profileName': 'Concurrent name',
      };
      h.uploadGate!.complete();
      await retry;
      expect(h.workspace['revision'], 28);
      expect(h.workspace['profileName'], 'Concurrent name');
      expect(h.workspace['projects'], hasLength(2));
    });

    test(
      'serialization preserves manifest, captured base, retry and identity',
      () {
        final op = PendingFabricatorOperation(
          id: 'owner_op',
          type: ProjectUploadRepository.operationType,
          payload: {'uid': 'owner', 'baseProject': project('p'), 'version': 1},
          stagedAssetPaths: ['/managed/a.jpg'],
          attempts: 3,
          nextRetryAt: DateTime.utc(2026, 9, 4),
          state: PendingFabricatorOperationState.syncing,
        );
        final restored = PendingFabricatorOperation.fromJson(
          jsonDecode(jsonEncode(op.toJson())) as Map,
        );
        expect(restored.toJson(), op.toJson());
      },
    );

    test(
      'missing source fails atomically without a partial staged directory',
      () async {
        final draft = await h.draft();
        await expectLater(
          h.outbox.stageAssets(
            operationId: 'atomic',
            sourcePaths: [...draft.assetPaths, '${root.path}/missing.jpg'],
          ),
          throwsStateError,
        );
        final pending = Directory('${root.path}/pending_fabricator_operations');
        expect(
          await pending.exists() ? await pending.list().toList() : [],
          isEmpty,
        );
        expect(h.outbox.operations.value, isEmpty);
      },
    );

    test('copy failure also removes unpublished temporary copies', () async {
      final draft = await h.draft();
      // A directory exists but cannot be copied as a File.
      await expectLater(
        h.outbox.stageAssets(
          operationId: 'atomic_copy',
          sourcePaths: [...draft.assetPaths, root.path],
        ),
        throwsA(anything),
      );
      final pending = Directory('${root.path}/pending_fabricator_operations');
      expect(
        await pending.exists() ? await pending.list().toList() : [],
        isEmpty,
      );
    });

    test(
      'staged files survive source deletion and restart; retry completes once',
      () async {
        final draft = await h.draft();
        await h.queued(draft);
        final before = h.outbox.operations.value.single;
        final staged = before.stagedAssetPaths.single;
        expect(staged, isNot(draft.assetPaths.single));
        await File(draft.assetPaths.single).delete();
        await h.restart();
        expect(h.outbox.operations.value.single.toJson(), before.toJson());
        expect(await File(staged).readAsBytes(), [1, 2, 3]);
        h.online = true;
        await h.repository.retry(before.id);
        expect(h.outbox.operations.value, isEmpty);
        expect(h.uploads, 1);
        expect(h.commits, 1);
      await eventually(() => h.refreshes >= 1);
        expect(h.workspace['revision'], 1);
        expect(await File(staged).exists(), isFalse);
      },
    );

    test(
      'missing staged file is a retained failure, never a partial project',
      () async {
        await h.queued(await h.draft());
        final op = h.outbox.operations.value.single;
        await File(op.stagedAssetPaths.single).delete();
        h.online = true;
        await expectLater(
          h.repository.retry(op.id),
          throwsA(isA<PendingFabricatorOperationException>()),
        );
        expect(
          h.outbox.operations.value.single.state,
          PendingFabricatorOperationState.failed,
        );
        expect(h.uploads, 0);
        expect(h.commits, 0);
      },
    );

    test(
      'same-project conflict retains assets and cannot overwrite on retry',
      () async {
        final base = project('existing');
        h.workspace['projects'] = [base];
        await h.queued(await h.draft(base: base));
        final op = h.outbox.operations.value.single;
        h.workspace['projects'] = [
          {...base, 'title': 'Changed remotely'},
        ];
        h.online = true;
        for (var i = 0; i < 2; i++) {
          await expectLater(
            h.repository.retry(op.id),
            throwsA(isA<PendingFabricatorOperationException>()),
          );
        }
        expect(
          h.outbox.operations.value.single.safeErrorCode,
          'ProjectUploadConflict',
        );
        expect(await File(op.stagedAssetPaths.single).exists(), isTrue);
        expect(h.commits, 0);
        await h.repository.discard(op.id);
        expect(await File(op.stagedAssetPaths.single).exists(), isFalse);
        expect(h.outbox.operations.value, isEmpty);
        expect(
          ((h.workspace['projects'] as List).single as Map)['title'],
          'Changed remotely',
        );
      },
    );

    test(
      'auth switch isolates list, retries and discard, original owner resumes',
      () async {
        await h.queued(await h.draft());
        final op = h.outbox.operations.value.single;
        h.switchTo('other');
        expect(await h.repository.watch().first, isEmpty);
        await expectLater(h.repository.retry(op.id), throwsStateError);
        await expectLater(h.repository.discard(op.id), throwsStateError);
        h.online = true;
        await h.outbox.runNow(op);
        expect(h.uploads, 0);
        expect(await File(op.stagedAssetPaths.single).exists(), isTrue);
        h.switchTo('owner');
        await h.repository.retry(op.id);
        expect(h.commits, 1);
      await eventually(() => h.refreshes >= 1);
      },
    );

    test(
      'session ABA during upload cannot commit and keeps original staged files',
      () async {
        await h.queued(await h.draft());
        final op = h.outbox.operations.value.single;
        h.online = true;
        h.uploadGate = Completer<void>();
        final retry = h.repository.retry(op.id);
        final failure = expectLater(
          retry,
          throwsA(isA<PendingFabricatorOperationException>()),
        );
        await eventually(() => h.uploads == 1);
        h.switchTo('other');
        h.switchTo('owner');
        h.uploadGate!.complete();
        await failure;
        expect(h.commits, 0);
        expect(await File(op.stagedAssetPaths.single).exists(), isTrue);
      },
    );

    test('runNow and processDue share a single in-flight execution', () async {
      await h.queued(await h.draft());
      final op = h.outbox.operations.value.single;
      h.online = true;
      h.uploadGate = Completer<void>();
      final first = h.outbox.retryNow(ProjectUploadRepository.operationType);
      await eventually(() => h.uploads == 1);
      final second = h.outbox.runNow(op);
      final due = h.outbox.processDue(
        type: ProjectUploadRepository.operationType,
      );
      await expectLater(h.repository.discard(op.id), throwsStateError);
      h.uploadGate!.complete();
      await Future.wait([first, second, due]);
      expect(h.uploads, 1);
      expect(h.commits, 1);
      await eventually(() => h.refreshes >= 1);
      await h.outbox.runNow(
        op,
      ); // Stale snapshots must not resurrect completion.
      expect(h.commits, 1);
      await eventually(() => h.refreshes >= 1);
    });

    test(
      'remote receipt survives cleanup failure, restart and later deletion',
      () async {
        await h.queued(await h.draft());
        final op = h.outbox.operations.value.single;
        h.online = true;
        h.failCleanup = true;
        await expectLater(
          h.repository.retry(op.id),
          throwsA(isA<PendingFabricatorOperationException>()),
        );
        expect(h.receipts, contains('owner/${op.id}'));
        expect(h.commits, 1);
      await eventually(() => h.refreshes >= 1);
        h.workspace = {
          'revision': 5,
          'projects': <dynamic>[],
          'profileName': 'Later edit',
        };
        await h.restart();
        await h.repository.retry(op.id);
        expect(h.commits, 1);
      await eventually(() => h.refreshes >= 1);
        expect(h.uploads, 1);
        expect(h.workspace['projects'], isEmpty);
        expect(h.workspace['revision'], 5);
        expect(h.outbox.operations.value, isEmpty);
      },
    );

    test(
      'duplicate queue calls preserve one immutable manifest and project ID',
      () async {
        final draft = await h.draft();
        await Future.wait([
          h.repository.enqueue(draft),
          h.repository.enqueue(draft),
        ]);
        await eventually(
          () =>
              h.outbox.operations.value.single.state ==
              PendingFabricatorOperationState.failed,
        );
        final before = h.outbox.operations.value.single.toJson();
        await h.repository.enqueue(
          ProjectUploadDraft(
            sessionKey: h.repository.captureSession(),
            operationId: draft.operationId,
            project: project('', title: 'Do not overwrite'),
            assetPaths: draft.assetPaths,
          ),
        );
        expect(h.outbox.operations.value.single.toJson(), before);
      },
    );
  });
}

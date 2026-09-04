import 'dart:async';
import 'package:app/features/architect_workspace/application/project_upload_use_cases.dart';
import 'package:app/features/architect_workspace/domain/project_uploads.dart';
import 'package:app/features/architect_workspace/presentation/cubit/project_upload_cubit.dart';
import 'package:app/features/architect_workspace/presentation/widgets/project_upload_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeUploads implements ProjectUploadsRepository {
  @override
  String captureSession() => 'session';
  final changes = StreamController<List<PendingProjectUpload>>.broadcast();
  final retried = <String>[];
  final discarded = <String>[];
  final queued = <ProjectUploadDraft>[];
  bool failRetry = false;
  @override
  Stream<List<PendingProjectUpload>> watch() => changes.stream;
  @override
  Future<void> enqueue(ProjectUploadDraft draft) async {
    queued.add(draft);
  }

  @override
  Future<void> retry(String id) async {
    retried.add(id);
    if (failRetry) throw StateError('Session changed');
  }

  @override
  Future<void> discard(String id) async {
    discarded.add(id);
  }
}

void main() {
  test(
    'Cubit routes queue through use case and retains draft identity',
    () async {
      final repository = FakeUploads();
      final cubit = ProjectUploadCubit(ProjectUploadUseCases(repository));
      const draft = ProjectUploadDraft(
        sessionKey: 'session',
        operationId: 'stable',
        project: {'id': 'project'},
        assetPaths: ['staged'],
      );
      await cubit.queue(draft);
      expect(repository.queued.single, same(draft));
      await cubit.close();
      await repository.changes.close();
    },
  );

  testWidgets(
    'queued and failed uploads render, retry and explicit discard work',
    (tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = FakeUploads();
      final cubit = ProjectUploadCubit(ProjectUploadUseCases(repository));
      addTearDown(() async {
        await cubit.close();
        await repository.changes.close();
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProjectUploadPanel(cubit: cubit)),
        ),
      );
      repository.changes.add(const [
        PendingProjectUpload(
          id: 'pending',
          title: 'A saved house project',
          status: 'pending',
        ),
        PendingProjectUpload(
          id: 'failed',
          title: 'Conflicting project',
          status: 'failed',
          error: 'ProjectUploadConflict',
        ),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Upload queued on this device'), findsOneWidget);
      expect(find.textContaining('Cloud conflict.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Retry upload').first);
      await tester.pump();
      expect(repository.retried, ['pending']);
      await tester.tap(find.byTooltip('Discard upload').last);
      await tester.pumpAndSettle();
      expect(repository.discarded, isEmpty);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.discarded, isEmpty);
      await tester.tap(find.byTooltip('Discard upload').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(repository.discarded, ['failed']);
    },
  );

  testWidgets('syncing disables actions; a session update clears queued UI', (
    tester,
  ) async {
    final repository = FakeUploads();
    final cubit = ProjectUploadCubit(ProjectUploadUseCases(repository));
    addTearDown(() async {
      await cubit.close();
      await repository.changes.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProjectUploadPanel(cubit: cubit)),
      ),
    );
    repository.changes.add(const [
      PendingProjectUpload(
        id: 'id',
        title: 'Private project',
        status: 'syncing',
      ),
    ]);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Retry upload',
            ),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Discard upload',
            ),
          )
          .onPressed,
      isNull,
    );
    repository.changes.add([]);
    await tester.pumpAndSettle();
    expect(find.text('Private project'), findsNothing);
  });

  testWidgets('retry error stays visible without losing the pending upload', (
    tester,
  ) async {
    final repository = FakeUploads()..failRetry = true;
    final cubit = ProjectUploadCubit(ProjectUploadUseCases(repository));
    addTearDown(() async {
      await cubit.close();
      await repository.changes.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProjectUploadPanel(cubit: cubit)),
      ),
    );
    repository.changes.add(const [
      PendingProjectUpload(id: 'id', title: 'House', status: 'failed'),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Retry upload'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Session changed'), findsOneWidget);
    expect(find.text('House'), findsOneWidget);
  });
}

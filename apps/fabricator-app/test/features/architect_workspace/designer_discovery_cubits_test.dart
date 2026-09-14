import 'dart:async';
import 'package:app/features/architect_workspace/domain/designer_library.dart';
import 'package:app/features/architect_workspace/domain/architect_inquiry.dart';
import 'package:app/features/architect_workspace/presentation/cubit/designer_library_cubit.dart';
import 'package:app/features/architect_workspace/presentation/cubit/designer_leads_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Library implements DesignerLibraryRepository {
  final rows = StreamController<List<DesignerLibraryDocument>?>();
  int subscriptions = 0;
  final deleted = <String>[];
  @override
  Future<void> deleteDraft(String documentId) async {
    deleted.add(documentId);
  }

  @override
  Stream<List<DesignerLibraryDocument>?> watchLibrary() {
    subscriptions++;
    return rows.stream;
  }
}

class _Leads implements DesignerInquiriesRepository {
  final rows = StreamController<List<ArchitectInquiry>>();
  int subscriptions = 0;
  @override
  Stream<List<ArchitectInquiry>> watchCurrentInquiries() {
    subscriptions++;
    return rows.stream;
  }
}

void main() {
  test('rejected designs are reachable and deleted listings stay hidden', () async {
    final repository = _Library();
    final cubit = DesignerLibraryCubit(WatchDesignerLibrary(repository));
    repository.rows.add([
      DesignerLibraryDocument('rejected', {'status': 'rejected', 'title': 'Door'}, DateTime(2026)),
      DesignerLibraryDocument('deleted', {'status': 'deleted', 'title': 'Door'}, DateTime(2026)),
    ]);
    await Future<void>.delayed(Duration.zero);
    cubit.selectStatus('rejected');
    expect(cubit.state.visible.single.id, 'rejected');
    cubit.search('door');
    expect(cubit.state.visible.single.id, 'rejected');
    await cubit.close();
    await repository.rows.close();
  });
  test(
    'library deletion uses the repository and rejects invalid IDs',
    () async {
      final repository = _Library();
      final cubit = DesignerLibraryCubit(WatchDesignerLibrary(repository));
      await cubit.deleteDraft('draft-id');
      expect(repository.deleted, ['draft-id']);
      await expectLater(cubit.deleteDraft('../other'), throwsArgumentError);
      expect(repository.deleted, ['draft-id']);
      await cubit.close();
      await repository.rows.close();
    },
  );
  test(
    'library filters without resubscribing and clears on account exit',
    () async {
      final repository = _Library();
      final cubit = DesignerLibraryCubit(WatchDesignerLibrary(repository));
      repository.rows.add([
        DesignerLibraryDocument('a', {
          'title': 'Walnut Door',
          'status': 'submitted',
        }, DateTime(2026)),
        DesignerLibraryDocument('b', {
          'title': 'Sliding Window',
          'status': 'approved',
        }, DateTime(2026)),
      ]);
      await Future<void>.delayed(Duration.zero);
      cubit.search('walnut');
      expect(cubit.state.visible.single.id, 'a');
      cubit.selectApproved(true);
      expect(cubit.state.visible, isEmpty);
      cubit.search('window');
      expect(cubit.state.visible.single.id, 'b');
      expect(repository.subscriptions, 1);
      repository.rows.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.signedIn, isFalse);
      expect(cubit.state.documents, isEmpty);
      await cubit.close();
      await repository.rows.close();
    },
  );

  test(
    'leads search uses homeowner, title and location without resubscribing',
    () async {
      final repository = _Leads();
      final cubit = DesignerLeadsCubit(WatchDesignerInquiries(repository));
      repository.rows.add([
        const ArchitectInquiry(
          id: 'one',
          homeownerName: 'Ali',
          projectTitle: 'Kitchen',
          projectType: 'Interior',
          location: 'Lahore',
          status: 'new',
          description: '',
          homeownerUid: 'h',
          architectUid: 'd',
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      for (final query in ['ALI', 'kitchen', 'lahore']) {
        cubit.search(query);
        expect(cubit.state.visible.single.id, 'one');
      }
      cubit.search('missing');
      expect(cubit.state.visible, isEmpty);
      expect(repository.subscriptions, 1);
      await cubit.close();
      await repository.rows.close();
    },
  );
}

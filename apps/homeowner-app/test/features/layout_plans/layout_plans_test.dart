import 'dart:async';
import 'dart:typed_data';
import 'package:app/features/layout_plans/domain/layout_plan.dart';
import 'package:app/features/layout_plans/domain/layout_plan_repository.dart';
import 'package:app/features/layout_plans/domain/layout_plan_use_cases.dart';
import 'package:app/features/layout_plans/presentation/bloc/layout_plan_cubit.dart';
import 'package:app/features/layout_plans/presentation/pages/layout_plans_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

LayoutBrief validBrief() =>
    LayoutBrief({'city': 'Lahore', 'width': '30', 'depth': '60'});
LayoutPlanRequest delivered({String status = 'delivered'}) => LayoutPlanRequest(
  id: 'request-1',
  brief: validBrief(),
  status: status,
  createdAt: DateTime(2026),
  latestVersionId: status == 'submitted' ? '' : 'v1',
);

class FakePlans implements LayoutPlanRepository {
  @override
  String? ownerUid = 'owner';
  final auth = StreamController<String?>.broadcast();
  final updates = StreamController<List<LayoutPlanRequest>>.broadcast();
  LayoutDraft draft = LayoutDraft(id: 'draft-1', brief: validBrief());
  List<LayoutPlanRequest> requests = [];
  List<LayoutPlanVersion> versions = [];
  int submissions = 0, responses = 0, generations = 0;
  bool failSubmit = false, failSave = false;
  Completer<String>? pendingSubmit;
  @override
  Stream<String?> get ownerChanges => auth.stream;
  @override
  Future<LayoutDraft> loadDraft({bool claimGuestDraft = false}) async => draft;
  @override
  Future<void> saveDraft(LayoutDraft value) async {
    if (failSave) throw Exception('disk');
    draft = value;
  }

  @override
  Future<void> clearDraft() async {}
  @override
  Future<LayoutReference?> pickReference() async => null;
  @override
  Future<String> submit(LayoutDraft draft) async {
    submissions++;
    if (failSubmit) throw Exception('offline');
    if (pendingSubmit != null) return pendingSubmit!.future;
    return draft.id;
  }

  @override
  Future<void> generateConcept(String requestId) async {
    generations++;
  }

  @override
  Stream<List<LayoutPlanRequest>> watchRequests() => Stream.value(requests);
  @override
  Stream<List<LayoutPlanVersion>> watchVersions(String requestId) =>
      Stream.value(versions);
  @override
  Future<void> respond(
    LayoutPlanRequest request, {
    required bool accept,
    required String note,
  }) async {
    responses++;
  }

  @override
  Future<Uint8List> readPdf(String path) async =>
      Uint8List.fromList('%PDF-test'.codeUnits);
  Future<void> dispose() async {
    await auth.close();
    await updates.close();
  }
}

void main() {
  test(
    'submitted requirements automatically request a generated concept',
    () async {
      final repo = FakePlans();
      final cubit = LayoutPlanCubit(repo);
      await cubit.initialize();
      await cubit.submit();
      await Future<void>.delayed(Duration.zero);
      expect(repo.submissions, 1);
      expect(repo.generations, 1);
      await cubit.close();
      await repo.dispose();
    },
  );
  test(
    'brief rejects non-finite dimensions, invalid counts and long notes',
    () {
      for (final width in ['NaN', 'Infinity', '0', '-1', '1001', '']) {
        expect(validBrief().change('width', width).validate(3), isNotNull);
      }
      expect(validBrief().change('bedrooms', '2.5').validate(3), isNotNull);
      expect(validBrief().change('notes', 'a' * 3001).validate(3), isNotNull);
      expect(validBrief().validate(3), isNull);
      expect(validBrief().toPayload()['width'], 30);
    },
  );
  test('draft round-trip keeps step, units and references', () {
    final draft = LayoutDraft(
      id: 'stable-id',
      brief: validBrief().change('unit', 'm'),
      step: 2,
      references: [
        const LayoutReference(
          name: 'sketch.jpg',
          localPath: '/saved/sketch.jpg',
        ),
      ],
    );
    final restored = LayoutDraft.fromJson(draft.toJson());
    expect(restored.id, 'stable-id');
    expect(restored.step, 2);
    expect(restored.brief['unit'], 'm');
    expect(restored.references.single.localPath, '/saved/sketch.jpg');
  });
  test('guest can save but cannot submit', () async {
    final repo = FakePlans()..ownerUid = null;
    final cubit = LayoutPlanCubit(repo);
    await cubit.initialize();
    cubit.change('city', 'Karachi');
    await cubit.save();
    expect(repo.draft.brief['city'], 'Karachi');
    expect(() => SubmitLayoutPlan(repo)(repo.draft), throwsStateError);
    expect(repo.submissions, 0);
    await cubit.close();
    await repo.dispose();
  });
  test('failed submit retains draft and retry uses same request ID', () async {
    final repo = FakePlans()..failSubmit = true;
    final cubit = LayoutPlanCubit(repo);
    await cubit.initialize();
    await cubit.submit();
    expect(cubit.state.error, isNotNull);
    expect(cubit.state.editing, isTrue);
    expect(cubit.state.draft!.id, 'draft-1');
    expect(cubit.state.busy, isFalse);
    repo.failSubmit = false;
    await cubit.submit();
    expect(cubit.state.selectedId, 'draft-1');
    expect(repo.submissions, 2);
    await cubit.close();
    await repo.dispose();
  });
  test('double tap cannot create concurrent submissions', () async {
    final repo = FakePlans()..pendingSubmit = Completer<String>();
    final cubit = LayoutPlanCubit(repo);
    await cubit.initialize();
    final first = cubit.submit();
    await cubit.submit();
    expect(repo.submissions, 1);
    repo.pendingSubmit!.complete('draft-1');
    await first;
    await cubit.close();
    await repo.dispose();
  });
  test('save failure is visible and never marked saved', () async {
    final repo = FakePlans()..failSave = true;
    final cubit = LayoutPlanCubit(repo);
    await cubit.initialize();
    expect(await cubit.save(), isFalse);
    expect(cubit.state.saved, isFalse);
    expect(cubit.state.error, contains('Could not save'));
    await cubit.close();
    await repo.dispose();
  });
  test('revision validation rejects empty note and stale request', () async {
    final repo = FakePlans();
    final respond = RespondToLayoutPlan(repo);
    expect(() => respond(delivered(), accept: false), throwsFormatException);
    expect(
      () => respond(delivered(status: 'completed'), accept: true),
      throwsStateError,
    );
    await respond(delivered(), accept: false, note: 'Larger kitchen');
    expect(repo.responses, 1);
    await repo.dispose();
  });
  test(
    'account change removes prior account requests and selected plan',
    () async {
      final repo = FakePlans()..requests = [delivered()];
      final cubit = LayoutPlanCubit(repo);
      await cubit.initialize();
      await Future<void>.delayed(Duration.zero);
      cubit.select('request-1');
      repo.ownerUid = null;
      repo.requests = [];
      repo.auth.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(cubit.state.selectedId, isNull);
      expect(cubit.state.requests, isEmpty);
      expect(cubit.state.signedIn, isFalse);
      await cubit.close();
      await repo.dispose();
    },
  );
  testWidgets('four-step flow fits a small phone and offers real submission', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = FakePlans();
    final cubit = LayoutPlanCubit(repo);
    await cubit.initialize();
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(value: cubit, child: const LayoutPlansPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tell us about your plot'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Make room for your family'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Add your inspiration'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Review your requirements'), findsOneWidget);
    expect(find.text('Submit request'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await cubit.close();
      await repo.dispose();
    });
  });
  testWidgets('empty request has no fabricated plan or download action', (
    tester,
  ) async {
    final repo = FakePlans()..requests = [delivered(status: 'submitted')];
    final cubit = LayoutPlanCubit(repo);
    await cubit.initialize();
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(value: cubit, child: const LayoutPlansPage()),
      ),
    );
    await tester.pumpAndSettle();
    cubit.select('request-1');
    await tester.pumpAndSettle();
    expect(find.text('View / download PDF'), findsNothing);
    await tester.scrollUntilVisible(
      find.text(
        'Your preliminary layout concept is being generated automatically from this brief.',
      ),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text(
        'Your preliminary layout concept is being generated automatically from this brief.',
      ),
      findsOneWidget,
    );
    expect(repo.generations, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await cubit.close();
      await repo.dispose();
    });
  });
}

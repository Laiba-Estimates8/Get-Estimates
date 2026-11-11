import 'dart:async';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/constants/module_nav.dart';
import 'package:office_suite/features/invoices/data/invoice_mapper.dart';
import 'package:office_suite/features/invoices/domain/invoice.dart';
import 'package:office_suite/features/invoices/domain/invoice_repository.dart';
import 'package:office_suite/features/invoices/domain/invoice_use_cases.dart';
import 'package:office_suite/features/invoices/presentation/invoice_cubit.dart';
import 'package:office_suite/features/invoices/presentation/invoices_page.dart';

const _workMilestoneTerms =
    '60% Advance; 30% after Installation of frame; 10% after glass installation & work completion.';

InvoiceDraft sampleDraft({
  int count = 2,
  String terms = 'Payment is due by the due date. Please retain your bank transaction reference.',
}) => InvoiceDraft(
  customerName: 'Test Customer',
  customerPhone: '0300 0000000',
  customerAddress: 'House 24, Example Street, Lahore',
  project: 'Aluminium windows - supply & installation',
  quotationReference: 'EST-2026-024',
  issuerName: 'Get Estimates',
  issuerContact: 'Lahore, Pakistan',
  invoiceDate: '2026-11-07',
  dueDate: '2026-11-22',
  items: List.generate(
    count,
    (index) => InvoiceLine(
      description: index.isEven
          ? 'Aluminium sliding window with clear glass, powder coated frame, hardware and installation. Opening ${index + 1}.'
          : 'Fixed window, clear glass and complete installation. Opening ${index + 1}.',
      unit: 'sq ft',
      quantityMilli: 1250,
      rateMinor: 10050,
    ),
  ),
  discountMinor: 100,
  taxBps: 1750,
  notes: 'Please quote the invoice number with your payment.',
  terms: terms,
);

OfficeInvoice sampleInvoice({
  String status = 'partial',
  int paidMinor = 1000,
  InvoiceDraft? draft,
  List<InvoiceMilestone> milestones = const [],
}) => OfficeInvoice(
  id: 'test-invoice-request-001',
  number: 'GE-INV-000001',
  sequence: 1,
  details: draft ?? sampleDraft(),
  status: status,
  paidMinor: paidMinor,
  createdBy: 'test-finance-user',
  createdAt: DateTime(2026, 11, 7, 12),
  voidReason: '',
  milestones: milestones,
);

class FakeInvoices implements InvoiceRepository {
  final records = StreamController<InvoiceRecords>.broadcast();
  final events = StreamController<List<InvoiceEvent>>.broadcast();
  final requestIds = <String>[];
  ({OfficeInvoice original, InvoiceDraft draft, String reason})? lastEdit;
  (String, int, String)? lastMilestoneDueDate;
  int attempts = 0;
  @override
  Stream<InvoiceRecords> watchRecords() => records.stream;
  @override
  Stream<List<InvoiceEvent>> watchEvents(String id) => events.stream;
  @override
  Future<Uint8List> loadQuotation(String invoiceId, int size) async =>
      Uint8List(0);
  @override
  Future<InvoiceResult<IssuedInvoice>> issue(
    InvoiceDraft draft,
    String requestId,
  ) async {
    requestIds.add(requestId);
    if (attempts++ == 0) {
      return const InvoiceError(InvoiceFailure.unavailable, 'Retry');
    }
    return const InvoiceSuccess(IssuedInvoice('id', 'GE-INV-000001'));
  }

  @override
  Future<InvoiceResult<InvoiceEvent>> recordPayment({
    required String invoiceId,
    required String requestId,
    required int amountMinor,
    required String paymentDate,
    required String method,
    required String reference,
    required String note,
  }) async => InvoiceSuccess(
    InvoiceEvent(
      type: 'payment',
      actorUid: 'test-user',
      createdAt: null,
      amountMinor: amountMinor,
      paymentDate: paymentDate,
      method: method,
      reference: reference,
      note: note,
    ),
  );
  @override
  Future<InvoiceResult<void>> setMilestoneDueDate(
    String invoiceId,
    int milestoneNumber,
    String dueDate,
  ) async {
    lastMilestoneDueDate = (invoiceId, milestoneNumber, dueDate);
    return const InvoiceSuccess(null);
  }

  @override
  Future<InvoiceResult<void>> cancel(String id, String reason) async =>
      const InvoiceSuccess(null);
  @override
  Future<InvoiceResult<void>> edit(
    OfficeInvoice original,
    InvoiceDraft draft,
    String reason,
    String requestId,
  ) async {
    lastEdit = (original: original, draft: draft, reason: reason);
    return const InvoiceSuccess(null);
  }

  @override
  Future<InvoiceResult<void>> recordResponse(
    String invoiceId,
    String requestId,
    String response,
  ) async => const InvoiceSuccess(null);
  Future<void> close() async {
    await records.close();
    await events.close();
  }
}

InvoiceCubit cubit(FakeInvoices repo) => InvoiceCubit(
  WatchInvoiceRecords(repo),
  WatchInvoiceEvents(repo),
  IssueOfficeInvoice(repo),
  EditOfficeInvoice(repo),
  RecordOfficeInvoicePayment(repo),
  SetOfficeInvoiceMilestoneDueDate(repo),
  CancelOfficeInvoice(repo),
  RecordOfficeInvoiceResponse(repo),
  LoadInvoiceQuotation(repo),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('money, quantity parsing and half-up rounding avoid decimal drift', () {
    expect(parseInvoiceDecimal('100.50', 2), 10050);
    expect(parseInvoiceDecimal('1.250', 3), 1250);
    expect(parseInvoiceDecimal('1.001', 2), isNull);
    expect(parseInvoiceDecimal('-1', 2), isNull);
    expect(parseInvoiceDecimal('NaN', 2), isNull);
    final draft = sampleDraft(count: 1);
    expect(draft.subtotalMinor, 12563);
    expect(draft.taxMinor, 2181);
    expect(draft.totalMinor, 14644);
  });
  test('status excludes paid/cancelled records from overdue and preserves partial balance', () {
    final date = DateTime(2026, 11, 23);
    expect(sampleInvoice().statusOn(date), 'Overdue');
    expect(sampleInvoice().statusOn(DateTime(2026, 11, 22)), 'Part paid');
    expect(sampleInvoice(status: 'paid').statusOn(date), 'Paid');
    expect(sampleInvoice(status: 'void').statusOn(date), 'Cancelled');
    expect(sampleInvoice().balanceMinor, sampleDraft().totalMinor - 1000);
  });
  test('invoice DTO mapping preserves issued snapshot and audit values', () {
    final draft = sampleDraft();
    final invoice = invoiceFromMap('request-001', {
      ...draft.toMap(),
      'number': 'GE-INV-000001',
      'sequence': 1,
      'status': 'partial',
      'paidMinor': 1000,
      'createdBy': 'finance-user',
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 11, 7)),
    });
    expect(invoice.details.toMap(), draft.toMap());
    expect(invoice.number, 'GE-INV-000001');
    expect(invoice.createdAt?.toUtc(), DateTime.utc(2026, 11, 7));
    final event = invoiceEventFromMap({
      'type': 'void',
      'actorUid': 'admin',
      'reason': 'Cancelled by customer',
    });
    expect(event.note, 'Cancelled by customer');
  });
  test('invoice sidebar is available only to authorized roles, including merged roles', () {
    for (final role in [
      'Admin',
      'SuperAdmin',
      'CTO',
      'OperationsManager',
      'FinanceAccounts',
    ]) {
      expect(
        modulesForRole(role).any((item) => item.route == routeInvoices),
        isTrue,
      );
    }
    for (final role in [
      '',
      'FSE',
      'Homeowner',
      'HR',
      'SalesManager',
      'Support',
    ]) {
      expect(
        modulesForRole(role).any((item) => item.route == routeInvoices),
        isFalse,
      );
    }
    expect(
      modulesForRoles(['FSE', 'FinanceAccounts'])
          .where((item) => item.route == routeInvoices),
      hasLength(1),
    );
  });
  group('InvoiceCubit', () {
    late FakeInvoices repo;
    setUp(() => repo = FakeInvoices());
    tearDown(() => repo.close());
    blocTest<InvoiceCubit, InvoiceState>(
      'loads cached records and exposes recovery after a stream error',
      build: () => cubit(repo),
      act: (bloc) async {
        bloc.start();
        repo.records.add(InvoiceRecords([sampleInvoice()], fromCache: true));
        await Future<void>.delayed(Duration.zero);
        repo.records.addError(StateError('offline'));
      },
      expect: () => [
        isA<InvoiceState>().having((s) => s.loading, 'loading', true),
        isA<InvoiceState>()
            .having((s) => s.records.fromCache, 'cache', true)
            .having((s) => s.loading, 'loading', false),
        isA<InvoiceState>().having((s) => s.error, 'error', isNotNull),
      ],
    );
    blocTest<InvoiceCubit, InvoiceState>(
      'retries an uncertain issuance with the same request ID',
      build: () => cubit(repo),
      act: (bloc) async {
        await bloc.issue(sampleDraft());
        await bloc.issue(sampleDraft());
      },
      expect: () => [
        isA<InvoiceState>().having((s) => s.busy, 'busy', true),
        isA<InvoiceState>().having((s) => s.error, 'error', 'Retry'),
        isA<InvoiceState>().having((s) => s.busy, 'busy', true),
        isA<InvoiceState>().having(
          (s) => s.notice,
          'issued',
          contains('GE-INV-000001'),
        ),
      ],
      verify: (_) => expect(repo.requestIds.toSet(), hasLength(1)),
    );
    blocTest<InvoiceCubit, InvoiceState>(
      'payment and cancellation commands report successful results',
      build: () => cubit(repo),
      act: (bloc) async {
        expect(
          await bloc.pay(
            invoiceId: 'id',
            amountMinor: 1000,
            paymentDate: '2026-11-07',
            method: 'cash',
            reference: 'receipt',
            note: '',
          ),
          isA<InvoiceEvent>().having(
            (event) => event.amountMinor,
            'payment amount',
            1000,
          ),
        );
        expect(await bloc.cancel('id', 'Customer requested'), true);
      },
      expect: () => [
        isA<InvoiceState>().having((s) => s.busy, 'busy', true),
        isA<InvoiceState>().having(
          (s) => s.notice,
          'notice',
          'Payment recorded.',
        ),
        isA<InvoiceState>().having((s) => s.busy, 'busy', true),
        isA<InvoiceState>().having(
          (s) => s.notice,
          'notice',
          contains('cancelled'),
        ),
      ],
    );
  });
  testWidgets('unpaid invoice opens prefilled and saves as a revision', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeInvoices();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: InvoicesPage(createCubit: () => cubit(repo))),
      ),
    );
    final original = sampleInvoice(status: 'issued', paidMinor: 0);
    repo.records.add(InvoiceRecords([original]));
    await tester.pumpAndSettle();
    await tester.tap(find.text(original.number));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit invoice'));
    await tester.pumpAndSettle();
    final name = find.widgetWithText(TextFormField, 'Customer name');
    expect(
      tester.widget<TextFormField>(name).controller!.text,
      'Test Customer',
    );
    await tester.enterText(name, 'Corrected customer');
    final reason = find.widgetWithText(TextFormField, 'Reason for editing');
    await tester.ensureVisible(reason);
    await tester.enterText(reason, 'Correct spelling');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes').last);
    await tester.pumpAndSettle();
    expect(repo.lastEdit?.original.id, original.id);
    expect(repo.lastEdit?.draft.customerName, 'Corrected customer');
    expect(repo.lastEdit?.draft.items.first.unit, 'sq ft');
    expect(repo.lastEdit?.reason, 'Correct spelling');
    await tester.pumpWidget(const SizedBox());
    await repo.close();
  });
  testWidgets('only the next unpaid milestone can be scheduled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeInvoices();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: InvoicesPage(createCubit: () => cubit(repo))),
      ),
    );
    final draft = sampleDraft();
    final first = draft.totalMinor ~/ 2;
    final second = draft.totalMinor - first;
    final initial = sampleInvoice(
      draft: draft,
      milestones: [
        InvoiceMilestone(50, first, 1000, draft.dueDate),
        InvoiceMilestone(50, second, 0, null),
      ],
    );
    repo.records.add(InvoiceRecords([initial]));
    await tester.pumpAndSettle();
    await tester.tap(find.text(initial.number));
    await tester.pump();
    repo.events.add([]);
    await tester.pumpAndSettle();
    final setDate = find.text('Set milestone 2 due date');
    expect(setDate, findsNothing);

    repo.records.add(
      InvoiceRecords([
        sampleInvoice(
          draft: draft,
          paidMinor: first,
          milestones: [
            InvoiceMilestone(50, first, first, draft.dueDate),
            InvoiceMilestone(50, second, 0, null),
          ],
        ),
      ]),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(setDate);
    await tester.tap(setDate);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(repo.lastMilestoneDueDate, (initial.id, 2, draft.invoiceDate));
    await tester.pumpWidget(const SizedBox());
    await repo.close();
  });

  testWidgets('invoice draft survives back and minimize until closed', (
    tester,
  ) async {
    final repo = FakeInvoices();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: InvoicesPage(createCubit: () => cubit(repo))),
      ),
    );
    repo.records.add(const InvoiceRecords([]));
    await tester.pumpAndSettle();
    final create = find.text('Create invoice');
    final resume = find.text('Resume draft');
    final name = find.widgetWithText(TextFormField, 'Customer name');
    await tester.tap(create);
    await tester.pumpAndSettle();
    await tester.enterText(name, 'Draft customer');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(name, findsNothing);
    await tester.tap(resume);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(name).controller!.text,
      'Draft customer',
    );

    await tester.tapAt(const Offset(3, 3));
    await tester.pumpAndSettle();
    expect(name, findsNothing);
    await tester.tap(resume);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Minimize invoice draft'));
    await tester.pumpAndSettle();
    expect(name, findsNothing);
    await tester.tap(resume);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(name).controller!.text,
      'Draft customer',
    );
    await tester.tap(find.byTooltip('Close invoice form'));
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(name).controller!.text, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await repo.close();
  });

  for (final width in [390.0, 1440.0]) {
    testWidgets(
      'invoice register, details and creation form fit a $width viewport',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = FakeInvoices();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: InvoicesPage(createCubit: () => cubit(repo))),
          ),
        );
        repo.records.add(
          InvoiceRecords([
            sampleInvoice(draft: sampleDraft(terms: _workMilestoneTerms)),
          ]),
        );
        await tester.pumpAndSettle();
        expect(find.text('GE-INV-000001'), findsOneWidget);
        if (width < 600) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -650));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('GE-INV-000001'));
        await tester.pump();
        repo.events.add([
          const InvoiceEvent(
            type: 'issued',
            actorUid: 'demo',
            createdAt: null,
            amountMinor: 0,
            paymentDate: '',
            method: '',
            reference: '',
            note: '',
          ),
        ]);
        await tester.pumpAndSettle();
        expect(find.text('Customer & site'), findsOneWidget);
        expect(find.text('Edit invoice'), findsNothing);
        if (width >= 600) {
          expect(find.text('Milestone schedule'), findsOneWidget);
          expect(find.text('Milestone 1 (60%)'), findsOneWidget);
          expect(find.text('Milestone 2 (30%)'), findsOneWidget);
          expect(find.text('Milestone 3 (10%)'), findsOneWidget);
          expect(find.text('after Installation of frame'), findsOneWidget);
          expect(
            find.text('after glass installation & work completion.'),
            findsOneWidget,
          );
        }
        expect(find.text('View / download PDF'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Close invoice'));
        await tester.pumpAndSettle();
        if (width < 600) {
          await tester.drag(find.byType(ListView).first, const Offset(0, 650));
          await tester.pumpAndSettle();
        }
        await tester.enterText(find.byType(TextField).first, 'no-match');
        await tester.pumpAndSettle();
        expect(find.text('No invoices match your search.'), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, 900));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Create invoice'));
        await tester.pumpAndSettle();
        expect(
          find.text('Number assigned automatically when issued.'),
          findsOneWidget,
        );
        expect(find.text('Customer name'), findsOneWidget);
        final milestones = find.widgetWithText(SwitchListTile, 'Milestones');
        await tester.ensureVisible(milestones);
        await tester.tap(milestones);
        await tester.pumpAndSettle();
        expect(find.text('Payment split'), findsOneWidget);
        expect(find.text('Schedule summary'), findsNothing);
        expect(find.text('Days after payment'), findsNothing);
        final addMilestone = find.text('Add milestone');
        await tester.ensureVisible(addMilestone);
        await tester.tap(addMilestone);
        await tester.pumpAndSettle();
        for (final (index, percent) in ['50', '25', '25'].indexed) {
          final field = find.widgetWithText(
            TextFormField,
            'Milestone ${index + 1} (%)',
          );
          await tester.ensureVisible(field);
          await tester.enterText(field, percent);
          await tester.pump();
        }
        final remove = find.byTooltip('Remove milestone 3');
        await tester.ensureVisible(remove);
        await tester.tap(remove);
        await tester.pumpAndSettle();
        expect(find.text('Milestone 3 (%)'), findsNothing);
        final quantity = find.widgetWithText(TextFormField, 'Quantity');
        final measurement = find.widgetWithText(TextFormField, 'RFT/SFT');
        bool isEnabled(Finder field) => tester
            .widget<TextField>(
              find.descendant(of: field, matching: find.byType(TextField)),
            )
            .enabled!;
        await tester.ensureVisible(quantity);
        await tester.enterText(quantity, '2');
        await tester.pump();
        expect(isEnabled(measurement), false);
        await tester.enterText(quantity, '');
        await tester.pump();
        expect(isEnabled(measurement), true);
        await tester.ensureVisible(measurement);
        await tester.enterText(measurement, '12.5');
        await tester.pump();
        expect(isEnabled(quantity), false);
        final rate = find.widgetWithText(TextFormField, 'Rate (PKR)');
        await tester.ensureVisible(rate);
        await tester.enterText(rate, '100');
        await tester.pumpAndSettle();
        expect(find.text('PKR 1,250.00'), findsOneWidget);
        await tester.ensureVisible(measurement);
        await tester.enterText(measurement, '');
        await tester.pumpAndSettle();
        expect(isEnabled(quantity), true);
        expect(find.text('PKR 100.00'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await repo.close();
      },
    );
  }
}

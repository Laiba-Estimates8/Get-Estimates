import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/invoice.dart';
import '../domain/invoice_use_cases.dart';

String newInvoiceRequestId() {
  final random = Random.secure();
  return List.generate(
    24,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

class InvoiceState {
  const InvoiceState({
    this.records = const InvoiceRecords([]),
    this.loading = true,
    this.busy = false,
    this.error,
    this.notice,
    this.events = const [],
    this.eventsLoading = false,
    this.eventsError,
  });
  final InvoiceRecords records;
  final bool loading, busy, eventsLoading;
  final String? error, notice, eventsError;
  final List<InvoiceEvent> events;
  InvoiceState copy({
    InvoiceRecords? records,
    bool? loading,
    bool? busy,
    String? error,
    String? notice,
    List<InvoiceEvent>? events,
    bool? eventsLoading,
    String? eventsError,
  }) => InvoiceState(
    records: records ?? this.records,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    error: error,
    notice: notice,
    events: events ?? this.events,
    eventsLoading: eventsLoading ?? this.eventsLoading,
    eventsError: eventsError,
  );
}

class InvoiceCubit extends Cubit<InvoiceState> {
  InvoiceCubit(
    this.watchRecords,
    this.watchEvents,
    this.issueInvoice,
    this.editInvoice,
    this.recordPayment,
    this.setMilestoneDueDate,
    this.cancelInvoice,
    this.recordResponse,
    this.loadQuotation,
  ) : super(const InvoiceState());
  final WatchInvoiceRecords watchRecords;
  final WatchInvoiceEvents watchEvents;
  final IssueOfficeInvoice issueInvoice;
  final EditOfficeInvoice editInvoice;
  final RecordOfficeInvoicePayment recordPayment;
  final SetOfficeInvoiceMilestoneDueDate setMilestoneDueDate;
  final CancelOfficeInvoice cancelInvoice;
  final RecordOfficeInvoiceResponse recordResponse;
  final LoadInvoiceQuotation loadQuotation;
  StreamSubscription<InvoiceRecords>? _records;
  StreamSubscription<List<InvoiceEvent>>? _events;
  String? _issuePayload, _issueId, _paymentPayload, _paymentId;
  String? _responsePayload, _responseId;
  String? _editPayload, _editId;

  void start() {
    _records?.cancel();
    emit(state.copy(loading: true));
    _records = watchRecords().listen(
      (records) {
        if (!isClosed) emit(state.copy(records: records, loading: false));
      },
      onError: (Object _) {
        if (!isClosed) {
          emit(
            state.copy(
              loading: false,
              error: 'Invoice records could not be loaded. Check your connection and account access, then retry.',
            ),
          );
        }
      },
    );
  }

  void select(String id) {
    _events?.cancel();
    emit(state.copy(events: [], eventsLoading: true));
    _events = watchEvents(id).listen(
      (events) {
        if (!isClosed) emit(state.copy(events: events, eventsLoading: false));
      },
      onError: (Object _) {
        if (!isClosed) {
          emit(
            state.copy(
              eventsLoading: false,
              eventsError:
                  'History could not be loaded. Reopen this invoice to retry.',
            ),
          );
        }
      },
    );
  }

  Future<IssuedInvoice?> issue(InvoiceDraft draft) async {
    if (state.busy) return null;
    final payload = jsonEncode(draft.toMap());
    if (_issuePayload != payload) {
      _issuePayload = payload;
      _issueId = newInvoiceRequestId();
    }
    emit(state.copy(busy: true));
    final result = await issueInvoice(draft, _issueId!);
    if (isClosed) return null;
    switch (result) {
      case InvoiceSuccess<IssuedInvoice>(:final value):
        _issuePayload = null;
        _issueId = null;
        emit(
          state.copy(busy: false, notice: '${value.number} issued and saved.'),
        );
        return value;
      case InvoiceError<IssuedInvoice>(:final message):
        emit(state.copy(busy: false, error: message));
        return null;
    }
  }

  Future<bool> edit(
    OfficeInvoice original,
    InvoiceDraft draft,
    String reason,
  ) async {
    if (state.busy) return false;
    final payload = jsonEncode([
      original.id,
      original.revision,
      draft.toMap(),
      reason,
    ]);
    if (_editPayload != payload) {
      _editPayload = payload;
      _editId = newInvoiceRequestId();
    }
    emit(state.copy(busy: true));
    final result = await editInvoice(original, draft, reason, _editId!);
    if (isClosed) return false;
    switch (result) {
      case InvoiceSuccess<void>():
        _editPayload = null;
        _editId = null;
        emit(state.copy(busy: false, notice: '${original.number} updated.'));
        return true;
      case InvoiceError<void>(:final message):
        emit(state.copy(busy: false, error: message));
        return false;
    }
  }

  Future<InvoiceEvent?> pay({
    required String invoiceId,
    required int amountMinor,
    required String paymentDate,
    required String method,
    required String reference,
    required String note,
  }) async {
    if (state.busy) return null;
    final payload = jsonEncode([
      invoiceId,
      amountMinor,
      paymentDate,
      method,
      reference,
      note,
    ]);
    if (_paymentPayload != payload) {
      _paymentPayload = payload;
      _paymentId = newInvoiceRequestId();
    }
    emit(state.copy(busy: true));
    final result = await recordPayment(
      invoiceId: invoiceId,
      requestId: _paymentId!,
      amountMinor: amountMinor,
      paymentDate: paymentDate,
      method: method,
      reference: reference,
      note: note,
    );
    if (isClosed) return null;
    switch (result) {
      case InvoiceSuccess<InvoiceEvent>(:final value):
        _paymentPayload = null;
        _paymentId = null;
        emit(state.copy(busy: false, notice: 'Payment recorded.'));
        return value;
      case InvoiceError<InvoiceEvent>(:final message):
        emit(state.copy(busy: false, error: message));
        return null;
    }
  }

  Future<void> scheduleMilestone(
    String id,
    int milestoneNumber,
    String dueDate,
  ) async {
    if (state.busy) return;
    emit(state.copy(busy: true));
    final result = await setMilestoneDueDate(id, milestoneNumber, dueDate);
    if (isClosed) return;
    switch (result) {
      case InvoiceSuccess<void>():
        emit(state.copy(busy: false, notice: 'Milestone due date saved.'));
      case InvoiceError<void>(:final message):
        emit(state.copy(busy: false, error: message));
    }
  }

  Future<bool> cancel(String id, String reason) async {
    if (state.busy) return false;
    emit(state.copy(busy: true));
    final result = await cancelInvoice(id, reason);
    if (isClosed) return false;
    switch (result) {
      case InvoiceSuccess<void>():
        emit(
          state.copy(
            busy: false,
            notice: 'Invoice cancelled. Its number and complete record are retained.',
          ),
        );
        return true;
      case InvoiceError<void>(:final message):
        emit(state.copy(busy: false, error: message));
        return false;
    }
  }

  Future<bool> respond(String id, String response) async {
    if (state.busy) return false;
    final payload = '$id/$response';
    if (_responsePayload != payload) {
      _responsePayload = payload;
      _responseId = newInvoiceRequestId();
    }
    emit(state.copy(busy: true));
    final result = await recordResponse(id, _responseId!, response);
    if (isClosed) return false;
    switch (result) {
      case InvoiceSuccess<void>():
        _responsePayload = null;
        _responseId = null;
        emit(state.copy(busy: false, notice: 'Customer response recorded.'));
        return true;
      case InvoiceError<void>(:final message):
        emit(state.copy(busy: false, error: message));
        return false;
    }
  }

  @override
  Future<void> close() async {
    await _records?.cancel();
    await _events?.cancel();
    return super.close();
  }
}

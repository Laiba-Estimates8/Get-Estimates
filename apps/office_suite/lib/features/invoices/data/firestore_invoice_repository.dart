import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../domain/invoice.dart';
import '../domain/invoice_repository.dart';
import 'invoice_mapper.dart';

class FirestoreInvoiceRepository implements InvoiceRepository {
  FirestoreInvoiceRepository(this.firestore, this.functions);
  final FirebaseFirestore firestore;
  final FirebaseFunctions functions;

  @override
  Future<Uint8List> loadQuotation(String invoiceId, int size) async {
    final snapshot = await firestore
        .collection('office_invoices')
        .doc(invoiceId)
        .collection('quotation_chunks')
        .orderBy(FieldPath.documentId)
        .get();
    final builder = BytesBuilder(copy: false);
    for (final chunk in snapshot.docs) {
      builder.add((chunk.data()['bytes'] as Blob).bytes);
    }
    if (size <= 0 || builder.length != size) {
      throw const FormatException('Incomplete quotation PDF');
    }
    return builder.takeBytes();
  }

  @override
  Stream<InvoiceRecords> watchRecords() => firestore
      .collection('office_invoices')
      .orderBy('sequence', descending: true)
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) => InvoiceRecords(
          snapshot.docs
              .map((doc) => invoiceFromMap(doc.id, doc.data()))
              .toList(),
          fromCache: snapshot.metadata.isFromCache,
        ),
      );

  @override
  Stream<List<InvoiceEvent>> watchEvents(String invoiceId) => firestore
      .collection('office_invoices')
      .doc(invoiceId)
      .collection('events')
      .orderBy('createdAt')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => invoiceEventFromMap(doc.data()))
            .toList(),
      );

  Future<InvoiceResult<T>> _call<T>(
    String name,
    Map<String, dynamic> data,
    T Function(Map<String, dynamic>) decode,
  ) async {
    try {
      final response = await functions.httpsCallable(name).call(data);
      return InvoiceSuccess(
        decode(Map<String, dynamic>.from(response.data as Map)),
      );
    } on FirebaseFunctionsException catch (error) {
      final failure = switch (error.code) {
        'permission-denied' || 'unauthenticated' => InvoiceFailure.permission,
        'unavailable' ||
        'deadline-exceeded' ||
        'not-found' => InvoiceFailure.unavailable,
        'invalid-argument' || 'failed-precondition' => InvoiceFailure.invalid,
        'already-exists' || 'aborted' => InvoiceFailure.conflict,
        _ => InvoiceFailure.unknown,
      };
      return InvoiceError(failure, switch (failure) {
        InvoiceFailure.permission => 'Your account cannot manage invoices. Sign in with an authorized active account.',
        InvoiceFailure.unavailable => 'The invoice service is unavailable. Check your connection, then retry. Check records before creating another invoice.',
        InvoiceFailure.invalid || InvoiceFailure.conflict =>
          error.message ?? 'Check the invoice details and try again.',
        InvoiceFailure.unknown => 'The action could not be confirmed. Retry the same action or check saved records.',
      });
    } catch (_) {
      return const InvoiceError(
        InvoiceFailure.unknown,
        'The action could not be confirmed. Retry or check saved records.',
      );
    }
  }

  @override
  Future<InvoiceResult<IssuedInvoice>> issue(
    InvoiceDraft draft,
    String requestId,
  ) => _call('issueOfficeInvoice', {
    ...draft.toMap(),
    'requestId': requestId,
  }, (data) => IssuedInvoice(data['id'] as String, data['number'] as String));

  @override
  Future<InvoiceResult<void>> edit(
    OfficeInvoice original,
    InvoiceDraft draft,
    String reason,
    String requestId,
  ) => _call<void>('editOfficeInvoice', {
    ...draft.toMap(),
    'invoiceId': original.id,
    'expectedRevision': original.revision,
    'reason': reason,
    'requestId': requestId,
  }, (_) {});

  @override
  Future<InvoiceResult<InvoiceEvent>> recordPayment({
    required String invoiceId,
    required String requestId,
    required int amountMinor,
    required String paymentDate,
    required String method,
    required String reference,
    required String note,
  }) => _call(
    'recordOfficeInvoicePayment',
    {
      'invoiceId': invoiceId,
      'requestId': requestId,
      'amountMinor': amountMinor,
      'paymentDate': paymentDate,
      'method': method,
      'reference': reference,
      'note': note,
    },
    (data) => invoiceEventFromMap({
      'type': 'payment',
      'actorUid': '',
      'amountMinor': amountMinor,
      'paymentDate': paymentDate,
      'method': method,
      'reference': reference,
      'note': note,
      if (data['payment'] case final Map saved)
        ...Map<String, dynamic>.from(saved),
    }),
  );

  @override
  Future<InvoiceResult<void>> setMilestoneDueDate(
    String invoiceId,
    int milestoneNumber,
    String dueDate,
  ) => _call<void>('setOfficeInvoiceMilestoneDueDate', {
    'invoiceId': invoiceId,
    'milestoneNumber': milestoneNumber,
    'dueDate': dueDate,
  }, (_) {});

  @override
  Future<InvoiceResult<void>> cancel(String invoiceId, String reason) =>
      _call<void>('voidOfficeInvoice', {
        'invoiceId': invoiceId,
        'reason': reason,
      }, (_) {});

  @override
  Future<InvoiceResult<void>> recordResponse(
    String invoiceId,
    String requestId,
    String response,
  ) => _call<void>('recordOfficeInvoiceResponse', {
    'invoiceId': invoiceId,
    'requestId': requestId,
    'response': response,
  }, (_) {});
}

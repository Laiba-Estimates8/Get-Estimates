import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import 'data/firestore_invoice_repository.dart';
import 'domain/invoice_use_cases.dart';
import 'presentation/invoice_cubit.dart';

InvoiceCubit createInvoiceCubit() {
  final repository = FirestoreInvoiceRepository(
    FirebaseFirestore.instance,
    FirebaseFunctions.instanceFor(region: 'us-central1'),
  );
  return InvoiceCubit(
    WatchInvoiceRecords(repository),
    WatchInvoiceEvents(repository),
    IssueOfficeInvoice(repository),
    EditOfficeInvoice(repository),
    RecordOfficeInvoicePayment(repository),
    SetOfficeInvoiceMilestoneDueDate(repository),
    CancelOfficeInvoice(repository),
    RecordOfficeInvoiceResponse(repository),
    LoadInvoiceQuotation(repository),
  );
}

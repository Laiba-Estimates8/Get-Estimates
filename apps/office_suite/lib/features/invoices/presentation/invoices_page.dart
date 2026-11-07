import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:office_suite/theme/app_theme.dart';

import '../data/invoice_pdf.dart';
import '../domain/invoice.dart';
import '../invoice_dependencies.dart';
import 'invoice_cubit.dart';

const _green = Color(0xFF4C8F70);
const _tint = Color(0xFFEAF4EF);
String _date(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key, this.createCubit});
  final InvoiceCubit Function()? createCubit;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => (createCubit ?? createInvoiceCubit)()..start(),
    child: const _InvoiceWorkspace(),
  );
}

class _InvoiceWorkspace extends StatefulWidget {
  const _InvoiceWorkspace();
  @override
  State<_InvoiceWorkspace> createState() => _InvoiceWorkspaceState();
}

class _InvoiceWorkspaceState extends State<_InvoiceWorkspace> {
  String query = '', status = 'All';

  Future<void> _create() => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(
      value: context.read<InvoiceCubit>(),
      child: const _InvoiceForm(),
    ),
  );

  void _open(OfficeInvoice invoice) {
    context.read<InvoiceCubit>().select(invoice.id);
    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<InvoiceCubit>(),
        child: _InvoiceDetail(invoiceId: invoice.id),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<InvoiceCubit, InvoiceState>(
    listenWhen: (before, after) =>
        (after.notice != null && before.notice != after.notice),
    listener: (context, state) =>
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.notice!))),
    builder: (context, state) {
      final invoices = state.records.invoices;
      final active = invoices.where((invoice) => invoice.status != 'void');
      final visible = invoices.where((invoice) {
        final text =
            '${invoice.number} ${invoice.details.customerName} ${invoice.details.project} ${invoice.details.quotationReference}'
                .toLowerCase();
        return text.contains(query.toLowerCase()) &&
            (status == 'All' || invoice.statusOn(DateTime.now()) == status);
      }).toList();
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 20,
            runSpacing: 12,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Invoices', style: AppText.h1),
                  SizedBox(height: 5),
                  Text(
                    'Issue invoices, track payments and keep every record.',
                    style: AppText.bodySmall,
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: state.busy ? null : _create,
                icon: const Icon(Icons.add),
                label: const Text('Create invoice'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Metric(
                'Invoice records',
                '${invoices.length}',
                Icons.receipt_long_outlined,
              ),
              _Metric(
                'Total invoiced',
                invoiceMoney(
                  active.fold(
                    0,
                    (sum, invoice) => sum + invoice.details.totalMinor,
                  ),
                ),
                Icons.description_outlined,
              ),
              _Metric(
                'Collected',
                invoiceMoney(
                  active.fold(0, (sum, invoice) => sum + invoice.paidMinor),
                ),
                Icons.check_circle_outline,
              ),
              _Metric(
                'Outstanding',
                invoiceMoney(
                  active.fold(0, (sum, invoice) => sum + invoice.balanceMinor),
                ),
                Icons.account_balance_wallet_outlined,
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (state.records.fromCache)
            const _Message(
              'Showing cached records. Connect to the internet to issue invoices or record payments.',
            ),
          if (state.error != null)
            _Message(state.error!, retry: context.read<InvoiceCubit>().start),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 360,
                child: TextField(
                  onChanged: (value) => setState(() => query = value),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Search number, customer, project or quotation',
                  ),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items:
                      [
                            'All',
                            'Unpaid',
                            'Part paid',
                            'Paid',
                            'Overdue',
                            'Cancelled',
                          ]
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                  onChanged: (value) => setState(() => status = value!),
                ),
              ),
              IconButton(
                tooltip: 'Refresh records',
                onPressed: state.loading
                    ? null
                    : context.read<InvoiceCubit>().start,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (state.loading) const LinearProgressIndicator(),
          if (!state.loading && visible.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    size: 48,
                    color: _green,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    invoices.isEmpty
                        ? 'Your invoice register starts here.'
                        : 'No invoices match your search.',
                    style: AppText.h3,
                  ),
                  if (invoices.isEmpty)
                    const Text(
                      'Create an invoice to generate its permanent number and save its complete record.',
                    ),
                ],
              ),
            ),
          ...visible.map(
            (invoice) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _open(invoice),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Wrap(
                    spacing: 24,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 155,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invoice.number,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _green,
                              ),
                            ),
                            Text(
                              invoice.details.invoiceDate,
                              style: AppText.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 210,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invoice.details.customerName,
                              style: AppText.h3,
                            ),
                            Text(
                              invoice.details.project,
                              style: AppText.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 175,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invoiceMoney(invoice.details.totalMinor),
                              style: AppText.h3,
                            ),
                            Text(
                              'Due ${invoice.details.dueDate}',
                              style: AppText.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(invoice.statusOn(DateTime.now())),
                        backgroundColor: _tint,
                      ),
                      Text(
                        invoice.status == 'void'
                            ? 'Record retained'
                            : 'Balance ${invoiceMoney(invoice.balanceMinor)}',
                      ),
                      const Icon(Icons.chevron_right, color: _green),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.icon);
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 240,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _green),
            const SizedBox(height: 12),
            Text(label, style: AppText.bodySmall),
            const SizedBox(height: 5),
            Text(value, style: AppText.h3),
          ],
        ),
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.retry});
  final String text;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _tint,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        Expanded(child: Text(text)),
        if (retry != null)
          TextButton(onPressed: retry, child: const Text('Retry')),
      ],
    ),
  );
}

class _LineControllers {
  final description = TextEditingController(),
      quantity = TextEditingController(text: '1');
  final unit = TextEditingController(text: 'pcs'),
      rate = TextEditingController(text: '0');
  void dispose() {
    description.dispose();
    quantity.dispose();
    unit.dispose();
    rate.dispose();
  }

  InvoiceLine value() => InvoiceLine(
    description: description.text.trim(),
    unit: unit.text.trim(),
    quantityMilli: parseInvoiceDecimal(quantity.text, 3) ?? 0,
    rateMinor: parseInvoiceDecimal(rate.text, 2) ?? 0,
  );
}

class _InvoiceForm extends StatefulWidget {
  const _InvoiceForm();
  @override
  State<_InvoiceForm> createState() => _InvoiceFormState();
}

class _InvoiceFormState extends State<_InvoiceForm> {
  final form = GlobalKey<FormState>();
  final customer = TextEditingController(),
      phone = TextEditingController(),
      address = TextEditingController();
  final project = TextEditingController(), quotation = TextEditingController();
  final issuer = TextEditingController(text: 'Get Estimates'),
      issuerContact = TextEditingController();
  final notes = TextEditingController(), terms = TextEditingController();
  final discount = TextEditingController(text: '0'),
      tax = TextEditingController(text: '0');
  final lines = [_LineControllers()];
  DateTime invoiceDate = DateTime.now(),
      dueDate = DateTime.now().add(const Duration(days: 15));
  String? validation;

  @override
  void dispose() {
    for (final controller in [
      customer,
      phone,
      address,
      project,
      quotation,
      issuer,
      issuerContact,
      notes,
      terms,
      discount,
      tax,
    ]) {
      controller.dispose();
    }
    for (final line in lines) {
      line.dispose();
    }
    super.dispose();
  }

  InvoiceDraft? _draft() {
    if (!form.currentState!.validate()) return null;
    final draft = InvoiceDraft(
      customerName: customer.text.trim(),
      customerPhone: phone.text.trim(),
      customerAddress: address.text.trim(),
      project: project.text.trim(),
      quotationReference: quotation.text.trim(),
      issuerName: issuer.text.trim(),
      issuerContact: issuerContact.text.trim(),
      invoiceDate: _date(invoiceDate),
      dueDate: _date(dueDate),
      items: lines.map((line) => line.value()).toList(),
      discountMinor: parseInvoiceDecimal(discount.text, 2) ?? 0,
      taxBps: parseInvoiceDecimal(tax.text, 2) ?? 0,
      notes: notes.text.trim(),
      terms: terms.text.trim(),
    );
    final error =
        dueDate.isBefore(
          DateTime(invoiceDate.year, invoiceDate.month, invoiceDate.day),
        )
        ? 'Due date cannot precede invoice date.'
        : draft.discountMinor > draft.subtotalMinor
        ? 'Discount cannot exceed subtotal.'
        : draft.totalMinor <= 0
        ? 'Invoice total must be greater than zero.'
        : draft.subtotalMinor > 100000000000
        ? 'Invoice subtotal exceeds the supported limit.'
        : null;
    setState(() => validation = error);
    return error == null ? draft : null;
  }

  Future<void> _preview() async {
    final draft = _draft();
    if (draft != null) await _showPdf(context, draft);
  }

  Future<void> _issue() async {
    final draft = _draft();
    if (draft == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Issue this invoice?'),
        content: Text(
          'Total: ${invoiceMoney(draft.totalMinor)}\n\nA permanent sequential number will be generated. Customer, items, rates and totals will be locked. Review the preview before issuing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Review'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Issue invoice'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final result = await context.read<InvoiceCubit>().issue(draft);
    if (result != null && mounted) Navigator.pop(context);
  }

  Widget field(
    TextEditingController controller,
    String label, {
    bool required = false,
    int maxLength = 200,
    int maxLines = 1,
    String? Function(String)? check,
  }) => SizedBox(
    width: 340,
    child: TextFormField(
      controller: controller,
      maxLength: maxLength,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, counterText: ''),
      validator: (value) => required && value!.trim().isEmpty
          ? 'Required'
          : check?.call(value ?? ''),
    ),
  );

  Future<void> _pickDate(bool due) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: due ? dueDate : invoiceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (due) {
          dueDate = picked;
        } else {
          invoiceDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<InvoiceCubit, InvoiceState>(
    builder: (context, state) => PopScope(
      canPop: !state.busy,
      child: Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: SizedBox(
          width: 1060,
          height: MediaQuery.sizeOf(context).height * .92,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Create invoice', style: AppText.h2),
                          Text(
                            'Number assigned automatically when issued.',
                            style: AppText.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: state.busy
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: AbsorbPointer(
                  absorbing: state.busy,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (state.error != null) _Message(state.error!),
                          if (validation != null) _Message(validation!),
                          const Text('Customer & project', style: AppText.h3),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 14,
                            runSpacing: 14,
                            children: [
                              field(customer, 'Customer name', required: true),
                              field(phone, 'Phone', maxLength: 60),
                              field(
                                address,
                                'Billing address',
                                maxLength: 1000,
                                maxLines: 2,
                              ),
                              field(
                                project,
                                'Project / invoice title',
                                required: true,
                              ),
                              field(
                                quotation,
                                'Quotation reference (optional)',
                                maxLength: 150,
                              ),
                              field(issuer, 'Issued by', required: true),
                              field(
                                issuerContact,
                                'Issuer contact / address',
                                maxLength: 500,
                                maxLines: 2,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 20,
                            runSpacing: 10,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _pickDate(false),
                                icon: const Icon(Icons.calendar_today),
                                label: Text(
                                  'Invoice date: ${_date(invoiceDate)}',
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _pickDate(true),
                                icon: const Icon(Icons.event),
                                label: Text('Due date: ${_date(dueDate)}'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Items & specifications',
                            style: AppText.h3,
                          ),
                          const Text(
                            'Quantity: up to 3 decimals. Rate: PKR per unit, up to 2 decimals.',
                            style: AppText.bodySmall,
                          ),
                          ...lines.indexed.map(
                            (entry) => Card(
                              color: const Color(0xFFF5F9F7),
                              margin: const EdgeInsets.only(top: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'Item ${entry.$1 + 1}',
                                          style: AppText.h3,
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          tooltip: 'Remove item',
                                          onPressed: lines.length == 1
                                              ? null
                                              : () => setState(() {
                                                  lines
                                                      .removeAt(entry.$1)
                                                      .dispose();
                                                }),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 12,
                                      children: [
                                        field(
                                          entry.$2.description,
                                          'Description / specifications',
                                          required: true,
                                          maxLength: 500,
                                          maxLines: 2,
                                        ),
                                        SizedBox(
                                          width: 130,
                                          child: field(
                                            entry.$2.quantity,
                                            'Quantity',
                                            check: (value) {
                                              final number =
                                                  parseInvoiceDecimal(value, 3);
                                              return number == null ||
                                                      number <= 0 ||
                                                      number > 100000000
                                                  ? 'Invalid quantity'
                                                  : null;
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: 100,
                                          child: field(
                                            entry.$2.unit,
                                            'Unit',
                                            required: true,
                                            maxLength: 30,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 160,
                                          child: field(
                                            entry.$2.rate,
                                            'Rate (PKR)',
                                            check: (value) {
                                              final number =
                                                  parseInvoiceDecimal(value, 2);
                                              return number == null ||
                                                      number > 10000000000
                                                  ? 'Invalid rate'
                                                  : null;
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: lines.length >= 100
                                ? null
                                : () => setState(
                                    () => lines.add(_LineControllers()),
                                  ),
                            icon: const Icon(Icons.add),
                            label: const Text('Add item'),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Totals & payment terms',
                            style: AppText.h3,
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 14,
                            runSpacing: 14,
                            children: [
                              field(
                                discount,
                                'Discount (PKR)',
                                check: (value) =>
                                    parseInvoiceDecimal(value, 2) == null
                                    ? 'Invalid discount'
                                    : null,
                              ),
                              field(
                                tax,
                                'Tax (%)',
                                check: (value) {
                                  final number = parseInvoiceDecimal(value, 2);
                                  return number == null || number > 10000
                                      ? 'Use 0 to 100%'
                                      : null;
                                },
                              ),
                              field(
                                notes,
                                'Notes',
                                maxLength: 2000,
                                maxLines: 3,
                              ),
                              field(
                                terms,
                                'Payment terms / bank details',
                                maxLength: 2000,
                                maxLines: 3,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: state.busy ? null : _preview,
                      icon: const Icon(Icons.preview_outlined),
                      label: const Text('Preview & totals'),
                    ),
                    FilledButton.icon(
                      onPressed: state.busy ? null : _issue,
                      icon: state.busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock_outline),
                      label: Text(
                        state.busy ? 'Issuing...' : 'Issue & save invoice',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _showPdf(
  BuildContext context,
  InvoiceDraft draft, {
  OfficeInvoice? invoice,
  List<InvoiceEvent> events = const [],
}) async {
  await showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(12),
      child: SizedBox(
        width: 1000,
        height: MediaQuery.sizeOf(context).height * .94,
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    invoice?.number ?? 'Invoice preview - not issued',
                    style: AppText.h3,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Expanded(
              child: PdfPreview(
                build: (_) =>
                    InvoicePdf.build(draft, invoice: invoice, events: events),
                pdfFileName: '${invoice?.number ?? 'invoice-preview'}.pdf',
                canChangeOrientation: false,
                canChangePageFormat: false,
                allowPrinting: true,
                allowSharing: true,
                onError: (_, error) => const Center(
                  child: Text(
                    'PDF could not be generated. Close and try again.',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _InvoiceDetail extends StatelessWidget {
  const _InvoiceDetail({required this.invoiceId});
  final String invoiceId;
  @override
  Widget build(BuildContext context) => BlocBuilder<InvoiceCubit, InvoiceState>(
    builder: (context, state) {
      final invoice = state.records.invoices
          .where((item) => item.id == invoiceId)
          .firstOrNull;
      if (invoice == null) {
        return const AlertDialog(
          content: Text('Invoice is not available in the current records.'),
        );
      }
      final draft = invoice.details;
      final historyReady =
          !state.eventsLoading &&
          state.eventsError == null &&
          state.events.any((event) => event.type == 'issued') &&
          state.events
                  .where((event) => event.type == 'payment')
                  .fold<int>(0, (sum, event) => sum + event.amountMinor) ==
              invoice.paidMinor;
      return Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: SizedBox(
          width: 900,
          height: MediaQuery.sizeOf(context).height * .9,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(child: Text(invoice.number, style: AppText.h2)),
                    IconButton(
                      onPressed: state.busy
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    if (state.error != null) _Message(state.error!),
                    _Message(
                      '${invoice.statusOn(DateTime.now())} | Issued ${draft.invoiceDate} | Due ${draft.dueDate}\nInvoice number and issued details are permanent.',
                    ),
                    Text(draft.customerName, style: AppText.h2),
                    Text(draft.customerPhone),
                    Text(draft.customerAddress),
                    const SizedBox(height: 10),
                    Text(draft.project, style: AppText.h3),
                    if (draft.quotationReference.isNotEmpty)
                      Text('Quotation: ${draft.quotationReference}'),
                    const SizedBox(height: 12),
                    ...draft.items.map(
                      (item) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.description),
                        subtitle: Text(
                          '${NumberFormat('0.###').format(item.quantityMilli / 1000)} ${item.unit} x ${invoiceMoney(item.rateMinor)}',
                        ),
                        trailing: Text(invoiceMoney(item.amountMinor)),
                      ),
                    ),
                    const Divider(),
                    Text('Subtotal: ${invoiceMoney(draft.subtotalMinor)}'),
                    Text('Discount: ${invoiceMoney(draft.discountMinor)}'),
                    Text('Tax: ${invoiceMoney(draft.taxMinor)}'),
                    const SizedBox(height: 6),
                    Text(
                      'Total: ${invoiceMoney(draft.totalMinor)}',
                      style: AppText.h3,
                    ),
                    Text('Paid: ${invoiceMoney(invoice.paidMinor)}'),
                    Text(
                      invoice.status == 'void'
                          ? 'Cancelled amount: ${invoiceMoney(invoice.balanceMinor)}'
                          : 'Balance: ${invoiceMoney(invoice.balanceMinor)}',
                      style: AppText.h3,
                    ),
                    if (invoice.voidReason.isNotEmpty)
                      Text('Cancellation: ${invoice.voidReason}'),
                    const SizedBox(height: 14),
                    Text(
                      'Issued by: ${draft.issuerName}\n${draft.issuerContact}',
                    ),
                    if (draft.notes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('Notes\n${draft.notes}'),
                    ],
                    if (draft.terms.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('Payment terms\n${draft.terms}'),
                    ],
                    const SizedBox(height: 20),
                    const Text('Complete history', style: AppText.h3),
                    if (state.eventsLoading) const LinearProgressIndicator(),
                    if (state.eventsError != null) _Message(state.eventsError!),
                    ...state.events.map(
                      (event) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          event.type == 'payment'
                              ? Icons.payments_outlined
                              : event.type == 'void'
                              ? Icons.cancel_outlined
                              : Icons.receipt_long_outlined,
                          color: _green,
                        ),
                        title: Text(
                          event.type == 'payment'
                              ? '${invoiceMoney(event.amountMinor)} - ${event.method.replaceAll('_', ' ')}'
                              : event.type == 'void'
                              ? 'Invoice cancelled'
                              : 'Invoice issued',
                        ),
                        subtitle: SelectableText(
                          '${event.paymentDate.isEmpty ? '' : '${event.paymentDate} | '}${event.reference}\n${event.note}\nRecorded ${event.createdAt?.toLocal().toString() ?? 'pending'} | ${event.actorName}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SelectableText(
                      'Created by ${invoice.createdByName}\nCreated ${invoice.createdAt?.toLocal().toString() ?? ''}',
                      style: AppText.bodySmall,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: !historyReady
                          ? null
                          : () => _showPdf(
                              context,
                              draft,
                              invoice: invoice,
                              events: state.events,
                            ),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('View / download PDF'),
                    ),
                    if (invoice.status != 'void' && invoice.balanceMinor > 0)
                      FilledButton.icon(
                        onPressed: state.busy
                            ? null
                            : () => showDialog<void>(
                                context: context,
                                barrierDismissible: false,
                                builder: (_) => BlocProvider.value(
                                  value: context.read<InvoiceCubit>(),
                                  child: _PaymentForm(invoice: invoice),
                                ),
                              ),
                        icon: const Icon(Icons.add_card),
                        label: const Text('Record payment'),
                      ),
                    if (invoice.status != 'void' && invoice.paidMinor == 0)
                      TextButton(
                        onPressed: state.busy
                            ? null
                            : () => showDialog<void>(
                                context: context,
                                barrierDismissible: false,
                                builder: (_) => BlocProvider.value(
                                  value: context.read<InvoiceCubit>(),
                                  child: _CancelForm(invoice: invoice),
                                ),
                              ),
                        child: const Text('Cancel invoice'),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PaymentForm extends StatefulWidget {
  const _PaymentForm({required this.invoice});
  final OfficeInvoice invoice;
  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  final form = GlobalKey<FormState>();
  final amount = TextEditingController(),
      reference = TextEditingController(),
      note = TextEditingController();
  DateTime paymentDate = DateTime.now();
  String method = 'bank_transfer';
  @override
  void initState() {
    super.initState();
    final issued = DateTime.parse(widget.invoice.details.invoiceDate);
    if (paymentDate.isBefore(issued)) paymentDate = issued;
  }

  @override
  void dispose() {
    amount.dispose();
    reference.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<InvoiceCubit, InvoiceState>(
    builder: (context, state) => PopScope(
      canPop: !state.busy,
      child: AlertDialog(
        title: Text('Payment - ${widget.invoice.number}'),
        content: SizedBox(
          width: 430,
          child: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (state.error != null) _Message(state.error!),
                  Text(
                    'Outstanding: ${invoiceMoney(widget.invoice.balanceMinor)}',
                  ),
                  TextFormField(
                    controller: amount,
                    enabled: !state.busy,
                    decoration: const InputDecoration(
                      labelText: 'Amount (PKR)',
                    ),
                    validator: (value) {
                      final number = parseInvoiceDecimal(value ?? '', 2);
                      return number == null ||
                              number <= 0 ||
                              number > widget.invoice.balanceMinor
                          ? 'Enter an amount within the outstanding balance.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(labelText: 'Method'),
                    items: ['bank_transfer', 'cash', 'cheque', 'other']
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.replaceAll('_', ' ')),
                          ),
                        )
                        .toList(),
                    onChanged: state.busy
                        ? null
                        : (value) => setState(() => method = value!),
                  ),
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: paymentDate,
                              firstDate: DateTime.parse(
                                widget.invoice.details.invoiceDate,
                              ),
                              lastDate: DateTime(2100),
                            );
                            if (date != null) {
                              setState(() => paymentDate = date);
                            }
                          },
                    child: Text('Payment date: ${_date(paymentDate)}'),
                  ),
                  TextFormField(
                    controller: reference,
                    enabled: !state.busy,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Transaction / receipt reference',
                    ),
                  ),
                  TextFormField(
                    controller: note,
                    enabled: !state.busy,
                    maxLength: 1000,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Payment note',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: state.busy ? null : () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: state.busy
                ? null
                : () async {
                    if (!form.currentState!.validate()) return;
                    final ok = await context.read<InvoiceCubit>().pay(
                      invoiceId: widget.invoice.id,
                      amountMinor: parseInvoiceDecimal(amount.text, 2)!,
                      paymentDate: _date(paymentDate),
                      method: method,
                      reference: reference.text.trim(),
                      note: note.text.trim(),
                    );
                    if (ok && context.mounted) Navigator.pop(context);
                  },
            child: Text(state.busy ? 'Saving...' : 'Save payment'),
          ),
        ],
      ),
    ),
  );
}

class _CancelForm extends StatefulWidget {
  const _CancelForm({required this.invoice});
  final OfficeInvoice invoice;
  @override
  State<_CancelForm> createState() => _CancelFormState();
}

class _CancelFormState extends State<_CancelForm> {
  final form = GlobalKey<FormState>(), reason = TextEditingController();
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<InvoiceCubit, InvoiceState>(
    builder: (context, state) => PopScope(
      canPop: !state.busy,
      child: AlertDialog(
        title: const Text('Cancel invoice'),
        content: SizedBox(
          width: 430,
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.error != null) _Message(state.error!),
                const Text(
                  'The invoice number, issued details and history will remain in the register. This invoice will be marked cancelled.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reason,
                  enabled: !state.busy,
                  maxLength: 1000,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Cancellation reason',
                  ),
                  validator: (value) =>
                      value!.trim().isEmpty ? 'A reason is required.' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: state.busy ? null : () => Navigator.pop(context),
            child: const Text('Keep invoice'),
          ),
          FilledButton(
            onPressed: state.busy
                ? null
                : () async {
                    if (!form.currentState!.validate()) return;
                    final ok = await context.read<InvoiceCubit>().cancel(
                      widget.invoice.id,
                      reason.text.trim(),
                    );
                    if (ok && context.mounted) Navigator.pop(context);
                  },
            child: Text(state.busy ? 'Saving...' : 'Cancel invoice'),
          ),
        ],
      ),
    ),
  );
}

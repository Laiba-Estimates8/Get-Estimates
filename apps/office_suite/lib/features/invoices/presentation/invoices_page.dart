import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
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
  final _draftPortal = OverlayPortalController();
  LocalHistoryEntry? _draftEntry;

  void _create() {
    final entry = LocalHistoryEntry(
      impliesAppBarDismissal: false,
      onRemove: () {
        if (_draftEntry == null) return;
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _draftEntry = null);
      },
    );
    ModalRoute.of(context)!.addLocalHistoryEntry(entry);
    setState(() {
      _draftEntry = entry;
      _draftPortal.show();
    });
  }

  void _closeDraft() {
    final entry = _draftEntry;
    setState(() {
      _draftEntry = null;
      _draftPortal.hide();
    });
    entry?.remove();
  }

  @override
  void dispose() {
    final entry = _draftEntry;
    _draftEntry = null;
    entry?.remove();
    super.dispose();
  }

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
  Widget build(BuildContext context) => OverlayPortal.targetsRootOverlay(
    controller: _draftPortal,
    overlayChildBuilder: (context) => BlocBuilder<InvoiceCubit, InvoiceState>(
      builder: (context, state) => Offstage(
        offstage: _draftEntry == null,
        child: ExcludeFocus(
          excluding: _draftEntry == null,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ModalBarrier(
                color: Colors.black54,
                dismissible: !state.busy,
                onDismiss: () => _draftEntry?.remove(),
              ),
              SafeArea(
                child: FocusScope(
                  autofocus: true,
                  child: _InvoiceForm(
                    onClose: _closeDraft,
                    onMinimize: () => _draftEntry?.remove(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    child: ExcludeFocus(
      excluding: _draftEntry != null,
      child: _buildRegister(context),
    ),
  );

  Widget _buildRegister(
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
            '${invoice.number} ${invoice.details.customerName} ${invoice.details.workSummary} ${invoice.details.quotationReference}'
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
                label: Text(
                  _draftPortal.isShowing ? 'Resume draft' : 'Create invoice',
                ),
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
                            if (invoice.details.workSummary.isNotEmpty)
                              Text(
                                invoice.details.workSummary,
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
                              invoice.activeDueDate == null
                                  ? 'Paid in full'
                                  : 'Due ${invoice.activeDueDate}',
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
  _LineControllers([InvoiceLine? saved]) {
    if (saved == null) return;
    description.text = saved.description;
    rate.text = (saved.rateMinor / 100).toStringAsFixed(2);
    final value = (saved.quantityMilli / 1000).toStringAsFixed(3);
    if (saved.unit == 'pcs') {
      quantity.text = value;
    } else {
      measurementUnit = saved.unit;
      measurement.text = value;
    }
  }

  final description = TextEditingController(),
      quantity = TextEditingController(),
      measurement = TextEditingController();
  final rate = TextEditingController(text: '0');
  String measurementUnit = 'RFT';
  bool get hasQuantity => quantity.text.trim().isNotEmpty;
  bool get hasMeasurement => measurement.text.trim().isNotEmpty;

  void dispose() {
    description.dispose();
    quantity.dispose();
    measurement.dispose();
    rate.dispose();
  }

  InvoiceLine value() {
    final input = hasMeasurement ? measurement.text : quantity.text;
    return InvoiceLine(
      description: description.text.trim(),
      unit: hasMeasurement ? measurementUnit : 'pcs',
      quantityMilli: input.trim().isEmpty
          ? 1000
          : parseInvoiceDecimal(input, 3) ?? 0,
      rateMinor: parseInvoiceDecimal(rate.text, 2) ?? 0,
    );
  }
}

class _InvoiceForm extends StatefulWidget {
  const _InvoiceForm({this.original, this.onClose, this.onMinimize});
  final OfficeInvoice? original;
  final VoidCallback? onClose, onMinimize;
  @override
  State<_InvoiceForm> createState() => _InvoiceFormState();
}

class _InvoiceFormState extends State<_InvoiceForm> {
  final form = GlobalKey<FormState>();
  final customer = TextEditingController(),
      phone = TextEditingController(),
      address = TextEditingController();
  final quotation = TextEditingController();
  final categories = <String>{};
  InvoiceQuotation? attachment;
  String? attachmentError;
  bool pickingQuotation = false;
  bool useMilestones = false;
  final milestonePercentages = [
    TextEditingController(),
    TextEditingController(),
  ];
  final notes = TextEditingController(), terms = TextEditingController();
  final editReason = TextEditingController();
  final discount = TextEditingController(text: '0'),
      tax = TextEditingController(text: '0');
  final lines = [_LineControllers()];
  DateTime invoiceDate = DateTime.now(),
      dueDate = DateTime.now().add(const Duration(days: 15));
  String? validation;

  @override
  void initState() {
    super.initState();
    final original = widget.original;
    if (original == null) return;
    final saved = original.details;
    customer.text = saved.customerName;
    phone.text = saved.customerPhone;
    address.text = saved.customerAddress;
    quotation.text = saved.quotationReference;
    categories.addAll(saved.categories);
    notes.text = saved.notes;
    terms.text = saved.terms;
    discount.text = (saved.discountMinor / 100).toStringAsFixed(2);
    tax.text = (saved.taxBps / 100).toStringAsFixed(2);
    invoiceDate = DateTime.parse(saved.invoiceDate);
    dueDate = DateTime.parse(saved.dueDate);
    lines.single.dispose();
    lines
      ..clear()
      ..addAll(saved.items.map(_LineControllers.new));
    if (original.milestones.isNotEmpty) {
      useMilestones = true;
      for (final controller in milestonePercentages) {
        controller.dispose();
      }
      milestonePercentages
        ..clear()
        ..addAll(
          original.milestones.map(
            (row) => TextEditingController(text: row.percent.toString()),
          ),
        );
    }
  }

  @override
  void dispose() {
    for (final controller in [
      customer,
      phone,
      address,
      quotation,
      notes,
      terms,
      editReason,
      discount,
      tax,
      ...milestonePercentages,
    ]) {
      controller.dispose();
    }
    for (final line in lines) {
      line.dispose();
    }
    super.dispose();
  }

  InvoiceDraft _collectDraft() => InvoiceDraft(
    customerName: customer.text.trim(),
    customerPhone: phone.text.trim(),
    customerAddress: address.text.trim(),
    project: widget.original?.details.project ?? '',
    categories: InvoiceDraft.workCategories.where(categories.contains).toList(),
    quotationReference: quotation.text.trim(),
    quotationAttachment: attachment,
    issuerName: widget.original?.details.issuerName ?? invoiceIssuer,
    issuerContact: widget.original?.details.issuerContact ?? '',
    bankDetails: widget.original?.details.bankDetails ?? invoiceBankDetails,
    invoiceDate: _date(invoiceDate),
    dueDate: _date(dueDate),
    milestoneDays: useMilestones
        ? widget.original?.details.milestoneDays ?? 3
        : null,
    milestonePercentages: useMilestones
        ? milestonePercentages
              .map((field) => int.tryParse(field.text.trim()) ?? 0)
              .toList()
        : const [],
    items: lines.map((line) => line.value()).toList(),
    discountMinor: parseInvoiceDecimal(discount.text, 2) ?? 0,
    taxBps: parseInvoiceDecimal(tax.text, 2) ?? 0,
    notes: notes.text.trim(),
    terms: terms.text.trim(),
  );

  InvoiceDraft? _draft() {
    if (!form.currentState!.validate()) return null;
    final draft = _collectDraft();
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
        : useMilestones &&
              draft.milestonePercentages.fold(
                    0,
                    (sum, percent) => sum + percent,
                  ) !=
                  100
        ? 'Milestone percentages must add up to 100%.'
        : useMilestones && draft.milestoneAmounts.any((amount) => amount < 1)
        ? 'Each milestone must be worth at least PKR 0.01.'
        : null;
    setState(() => validation = error);
    return error == null ? draft : null;
  }

  Future<void> _preview() async {
    final draft = _draft();
    if (draft != null) await _showPdf(context, draft);
  }

  Future<void> _pickQuotation() async {
    setState(() {
      pickingQuotation = true;
      attachmentError = null;
    });
    try {
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (!mounted || selection == null) return;
      final file = selection.files.single;
      final bytes = file.bytes;
      if (file.name.length > 200 ||
          !file.name.toLowerCase().endsWith('.pdf') ||
          bytes == null ||
          bytes.length < 5 ||
          bytes.length > InvoiceQuotation.maxBytes ||
          String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        setState(
          () => attachmentError =
              'Choose a valid PDF up to ${InvoiceQuotation.maxMegabytes} MB with a file name of 200 characters or fewer.',
        );
        return;
      }
      setState(
        () => attachment = InvoiceQuotation(
          file.name,
          bytes.length,
          bytes: bytes,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => attachmentError =
              'The quotation could not be opened. Try selecting it again.',
        );
      }
    } finally {
      if (mounted) setState(() => pickingQuotation = false);
    }
  }

  Future<void> _save() async {
    final draft = _draft();
    if (draft == null) return;
    final original = widget.original;
    final editing = original != null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          editing
              ? 'Save changes to ${original.number}?'
              : 'Issue this invoice?',
        ),
        content: Text(
          'Total: ${invoiceMoney(draft.totalMinor)}\n\n'
          '${editing ? 'This revision is recorded in invoice history under the same invoice number.' : 'A permanent sequential number will be generated. Review the preview before issuing.'}'
          '${editing && original.customerResponse.isNotEmpty ? '\nThe customer response will return to Awaiting response.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Review'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(editing ? 'Save changes' : 'Issue invoice'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final cubit = context.read<InvoiceCubit>();
    final saved = original == null
        ? await cubit.issue(draft) != null
        : await cubit.edit(original, draft, editReason.text.trim());
    if (saved && mounted) _close();
  }

  void _close() {
    if (widget.onClose case final onClose?) {
      onClose();
    } else {
      Navigator.pop(context);
    }
  }

  Widget field(
    TextEditingController controller,
    String label, {
    bool required = false,
    int maxLength = 200,
    int maxLines = 1,
    double width = 340,
    TextInputType? keyboardType,
    String? Function(String)? check,
    bool enabled = true,
    String? hintText,
    Widget? suffixIcon,
    ValueChanged<String>? onChanged,
  }) => SizedBox(
    width: width,
    child: TextFormField(
      controller: controller,
      maxLength: maxLength,
      maxLines: maxLines,
      keyboardType: keyboardType,
      enabled: enabled,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        suffixIcon: suffixIcon,
        counterText: '',
        filled: true,
        fillColor: const Color(0xFFF1F6F3),
      ),
      validator: (value) => !enabled
          ? null
          : required && value!.trim().isEmpty
          ? 'Required'
          : check?.call(value ?? ''),
    ),
  );

  String? _checkLineSize(String value) {
    if (value.trim().isEmpty) return null;
    final amount = parseInvoiceDecimal(value, 3);
    return amount == null || amount <= 0 || amount > 100000000
        ? 'Enter a valid amount'
        : null;
  }

  List<Widget> _lineQuantityFields(_LineControllers line) => [
    field(
      line.quantity,
      'Quantity',
      width: 130,
      hintText: '1',
      enabled: !line.hasMeasurement,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
      check: _checkLineSize,
    ),
    field(
      line.measurement,
      'RFT/SFT',
      width: 184,
      enabled: !line.hasQuantity,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
      check: _checkLineSize,
      suffixIcon: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: line.measurementUnit,
            items: [
              const DropdownMenuItem(value: 'RFT', child: Text('RFT')),
              const DropdownMenuItem(value: 'SFT', child: Text('SFT')),
              if (line.measurementUnit != 'RFT' &&
                  line.measurementUnit != 'SFT')
                DropdownMenuItem(
                  value: line.measurementUnit,
                  child: Text(
                    line.measurementUnit,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: line.hasQuantity
                ? null
                : (unit) {
                    if (unit != null) {
                      setState(() => line.measurementUnit = unit);
                    }
                  },
          ),
        ),
      ),
    ),
  ];

  Widget _productCategoryPicker() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _tint,
      border: Border.all(color: const Color(0xFFA7CDB9)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _InvoiceComposerIcon(Icons.category_outlined),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Product category', style: AppText.h3),
                  Text('Select all that apply', style: AppText.bodySmall),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final category in InvoiceDraft.workCategories)
              FilterChip(
                label: Text(category),
                selected: categories.contains(category),
                backgroundColor: Colors.white,
                selectedColor: const Color(0xFFCFE9DA),
                side: const BorderSide(color: Color(0xFFAACDBB)),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    categories.add(category);
                  } else {
                    categories.remove(category);
                  }
                }),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _milestoneCard() => Material(
    color: const Color(0xFFF8FBF9),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFD6E7DE)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: _tint,
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 4,
            ),
            hoverColor: Colors.transparent,
            secondary: const _InvoiceComposerIcon(Icons.flag_outlined),
            title: Text('Milestones', style: AppText.h3),
            subtitle: const Text('Split this invoice into scheduled payments.'),
            value: useMilestones,
            onChanged: (value) => setState(() => useMilestones = value),
          ),
        ),
        if (useMilestones)
          Padding(padding: const EdgeInsets.all(14), child: _milestoneRows()),
      ],
    ),
  );

  Widget _milestoneRows() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Payment split', style: AppText.h3),
      const SizedBox(height: 10),
      for (final (index, controller) in milestonePercentages.indexed)
        Padding(
          key: ObjectKey(controller),
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE1EFE7),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Color(0xFF225D49),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: field(
                  controller,
                  'Milestone ${index + 1} (%)',
                  maxLength: 2,
                  keyboardType: TextInputType.number,
                  check: (value) {
                    final percent = int.tryParse(value.trim());
                    return percent == null || percent < 1 || percent > 99
                        ? 'Enter a whole percentage from 1 to 99.'
                        : null;
                  },
                ),
              ),
              if (milestonePercentages.length > 2)
                IconButton(
                  tooltip: 'Remove milestone ${index + 1}',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    setState(() => milestonePercentages.removeAt(index));
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => controller.dispose(),
                    );
                  },
                ),
            ],
          ),
        ),
      OutlinedButton.icon(
        onPressed: milestonePercentages.length == InvoiceDraft.maxMilestones
            ? null
            : () => setState(
                () => milestonePercentages.add(TextEditingController()),
              ),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Add milestone'),
      ),
    ],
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

  Widget _liveTotal(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      discount,
      tax,
      for (final line in lines) ...[line.quantity, line.measurement, line.rate],
    ]),
    builder: (context, _) {
      final draft = _collectDraft();
      final amount =
          draft.totalMinor >= 0 && draft.discountMinor <= draft.subtotalMinor
          ? invoiceMoney(draft.totalMinor)
          : 'Check the discount';
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _InvoiceComposerIcon(Icons.receipt_long_outlined),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Total payment', style: AppText.bodySmall),
              AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                child: Text(amount, key: ValueKey(amount), style: AppText.h3),
              ),
            ],
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => BlocBuilder<InvoiceCubit, InvoiceState>(
    builder: (context, state) => PopScope(
      canPop: !state.busy,
      child: Dialog(
        insetPadding: const EdgeInsets.all(12),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          width: 1060,
          height: MediaQuery.sizeOf(context).height * .92,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE2F0E9), Color(0xFFF7FAF8), Color(0xFFE6F2EF)],
            ),
          ),
          child: Column(
            children: [
              _InvoiceComposerHeader(
                onClose: state.busy ? null : _close,
                onMinimize: state.busy ? null : widget.onMinimize,
                invoiceNumber: widget.original?.number,
              ),
              Expanded(
                child: AbsorbPointer(
                  absorbing: state.busy,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (state.error != null) _Message(state.error!),
                          if (validation != null) _Message(validation!),
                          _InvoiceComposerSection(
                            number: '01',
                            title: 'Customer & site',
                            icon: Icons.person_outline_rounded,
                            children: [
                              Wrap(
                                spacing: 14,
                                runSpacing: 14,
                                children: [
                                  field(
                                    customer,
                                    'Customer name',
                                    required: true,
                                  ),
                                  field(
                                    phone,
                                    'Customer phone number',
                                    required: widget.original == null,
                                    maxLength: 60,
                                    keyboardType: TextInputType.phone,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _productCategoryPicker(),
                              const SizedBox(height: 12),
                              field(
                                address,
                                'Site address',
                                maxLength: 1000,
                                maxLines: 2,
                                width: double.infinity,
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  field(
                                    quotation,
                                    'Quotation reference (optional)',
                                    maxLength: 150,
                                  ),
                                  if (widget.original == null)
                                    OutlinedButton.icon(
                                      onPressed: pickingQuotation
                                          ? null
                                          : _pickQuotation,
                                      icon: const Icon(Icons.attach_file),
                                      label: Text(
                                        attachment == null
                                            ? 'Attach quotation PDF'
                                            : 'Replace quotation PDF',
                                      ),
                                    )
                                  else if (widget
                                          .original
                                          ?.details
                                          .quotationAttachment
                                      case final saved?)
                                    _InvoiceComposerTag(
                                      icon: Icons.attach_file,
                                      label: saved.name,
                                    ),
                                ],
                              ),
                              if (attachment case final file?)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.picture_as_pdf_outlined,
                                  ),
                                  title: Text(file.name),
                                  trailing: IconButton(
                                    tooltip: 'Remove draft attachment',
                                    onPressed: pickingQuotation
                                        ? null
                                        : () => setState(() {
                                            attachment = null;
                                            attachmentError = null;
                                          }),
                                    icon: const Icon(Icons.close),
                                  ),
                                )
                              else if (widget.original == null)
                                const Text(
                                  'Optional · PDF up to ${InvoiceQuotation.maxMegabytes} MB',
                                  style: AppText.bodySmall,
                                ),
                              if (attachmentError case final error?)
                                _Message(error),
                              const SizedBox(height: 14),
                              const _InvoiceComposerTag(
                                icon: Icons.verified_outlined,
                                label: 'Issued by $invoiceIssuer',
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
                                    label: Text(
                                      '${useMilestones ? 'First milestone due' : 'Due date'}: ${_date(dueDate)}',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _milestoneCard(),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _InvoiceComposerSection(
                            number: '02',
                            title: 'Items & specifications',
                            icon: Icons.inventory_2_outlined,
                            children: [
                              const Text(
                                'Enter Quantity or RFT/SFT for each item. If both are blank, the rate applies to 1 piece.',
                                style: AppText.bodySmall,
                              ),
                              ...lines.indexed.map(
                                (entry) => _InvoiceItemEntrance(
                                  key: ObjectKey(entry.$2),
                                  child: Card(
                                    elevation: 0,
                                    color: const Color(0xFFEAF3EE),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: const BorderSide(
                                        color: Color(0xFFD6E7DE),
                                      ),
                                    ),
                                    margin: const EdgeInsets.only(top: 12),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                                  Icons.delete_outline_rounded,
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
                                              ..._lineQuantityFields(entry.$2),
                                              SizedBox(
                                                width: 160,
                                                child: field(
                                                  entry.$2.rate,
                                                  'Rate (PKR)',
                                                  check: (value) {
                                                    final number =
                                                        parseInvoiceDecimal(
                                                          value,
                                                          2,
                                                        );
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
                            ],
                          ),
                          const SizedBox(height: 14),
                          _InvoiceComposerSection(
                            number: '03',
                            title: 'Payment summary',
                            icon: Icons.account_balance_wallet_outlined,
                            children: [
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
                                      final number = parseInvoiceDecimal(
                                        value,
                                        2,
                                      );
                                      return number == null || number > 10000
                                          ? 'Use 0 to 100%'
                                          : null;
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              const Text('Notes', style: AppText.h3),
                              const SizedBox(height: 8),
                              field(
                                notes,
                                'Invoice notes',
                                maxLength: 2000,
                                maxLines: 3,
                                width: double.infinity,
                              ),
                              const SizedBox(height: 18),
                              const Text('Payment terms', style: AppText.h3),
                              const SizedBox(height: 8),
                              field(
                                terms,
                                'Enter payment terms and conditions',
                                maxLength: 2000,
                                maxLines: 3,
                                width: double.infinity,
                              ),
                              const SizedBox(height: 18),
                              const Text('Bank details', style: AppText.h3),
                              const SizedBox(height: 8),
                              SelectableText(
                                widget.original?.details.bankDetails ??
                                    invoiceBankDetails,
                                style: AppText.body,
                              ),
                              if (widget.original != null) ...[
                                const SizedBox(height: 18),
                                field(
                                  editReason,
                                  'Reason for editing',
                                  required: true,
                                  maxLength: 1000,
                                  maxLines: 2,
                                  width: double.infinity,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  color: Color(0xFFF9FCFA),
                  border: Border(top: BorderSide(color: Color(0xFFD6E7DE))),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    _liveTotal(context),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: state.busy ? null : _preview,
                          icon: const Icon(Icons.preview_outlined),
                          label: const Text('Preview & totals'),
                        ),
                        FilledButton.icon(
                          onPressed: state.busy || pickingQuotation
                              ? null
                              : _save,
                          icon: state.busy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  widget.original == null
                                      ? Icons.lock_outline
                                      : Icons.save_outlined,
                                ),
                          label: Text(
                            widget.original == null
                                ? (state.busy ? 'Issuing...' : 'Issue & Save')
                                : (state.busy ? 'Saving...' : 'Save changes'),
                          ),
                        ),
                      ],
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

class _InvoiceComposerHeader extends StatelessWidget {
  const _InvoiceComposerHeader({
    required this.onClose,
    this.onMinimize,
    this.invoiceNumber,
  });

  final VoidCallback? onClose;
  final VoidCallback? onMinimize;
  final String? invoiceNumber;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF12382F), Color(0xFF236C57), Color(0xFF357D69)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: 52,
            top: -112,
            child: IgnorePointer(
              child: SizedBox.square(
                dimension: 272,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x16FFFFFF),
                    border: Border.fromBorderSide(
                      BorderSide(color: Color(0x30FFFFFF)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
            child: Row(
              children: [
                const _InvoiceComposerIcon(
                  Icons.receipt_long_outlined,
                  onDark: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invoiceNumber == null
                            ? 'Create invoice'
                            : 'Edit invoice',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        invoiceNumber ??
                            'Number assigned automatically when issued.',
                        style: const TextStyle(
                          color: Color(0xFFDBEEE6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onMinimize != null)
                  IconButton(
                    tooltip: 'Minimize invoice draft',
                    onPressed: onMinimize,
                    color: Colors.white,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                IconButton(
                  tooltip: 'Close invoice form',
                  onPressed: onClose,
                  color: Colors.white,
                  disabledColor: Colors.white38,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _InvoiceComposerIcon extends StatelessWidget {
  const _InvoiceComposerIcon(this.icon, {this.onDark = false});

  final IconData icon;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: onDark ? const Color(0x2EFFFFFF) : const Color(0xFFDCEEE4),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(
      icon,
      size: 20,
      color: onDark ? Colors.white : const Color(0xFF225D49),
    ),
  );
}

class _InvoiceComposerSection extends StatelessWidget {
  const _InvoiceComposerSection({
    required this.number,
    required this.title,
    required this.icon,
    required this.children,
  });

  final String number;
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xEFFFFFFF),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFD6E7DE)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0C12382F),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _InvoiceComposerIcon(icon),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: AppText.h3)),
              Text(
                number,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF3B6657),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );
}

class _InvoiceComposerTag extends StatelessWidget {
  const _InvoiceComposerTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 16, color: const Color(0xFF225D49)),
    backgroundColor: _tint,
    side: BorderSide.none,
    label: Text(label),
  );
}

class _InvoiceItemEntrance extends StatelessWidget {
  const _InvoiceItemEntrance({required super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      child: child,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - progress)),
          child: child,
        ),
      ),
    );
  }
}

Future<void> _showPdf(
  BuildContext context,
  InvoiceDraft draft, {
  OfficeInvoice? invoice,
  List<InvoiceEvent> events = const [],
}) => _showPdfDocument(
  context,
  title: invoice?.number ?? 'Invoice preview - not issued',
  fileName: '${invoice?.number ?? 'invoice-preview'}.pdf',
  load: () => InvoicePdf.build(draft, invoice: invoice, events: events),
);

Future<void> _showPaymentReceipt(
  BuildContext context,
  OfficeInvoice invoice,
  InvoiceEvent payment,
) => _showPdfDocument(
  context,
  title: 'Receipt · ${invoice.number}',
  fileName: '${payment.receipt!.reference}.pdf',
  load: () => InvoicePdf.buildReceipt(invoice, payment),
);

Future<void> _showPdfDocument(
  BuildContext context, {
  required String title,
  required String fileName,
  required Future<Uint8List> Function() load,
}) async {
  Future<Uint8List>? pdf;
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
                    title,
                    style: AppText.h3,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
                build: (_) => pdf ??= load(),
                pdfFileName: fileName,
                canChangeOrientation: false,
                canChangePageFormat: false,
                allowPrinting: true,
                allowSharing: true,
                onError: (_, error) => const Center(
                  child: Text('PDF could not be opened. Close and try again.'),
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
      final termMilestones = invoice.termMilestones;
      final activeMilestoneIndex = invoice.milestones.indexWhere(
        (row) => row.balanceMinor > 0,
      );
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
              _InvoiceDetailHeader(
                invoice: invoice,
                onClose: state.busy ? null : () => Navigator.pop(context),
              ),
              Expanded(
                child: ColoredBox(
                  color: const Color(0xFFF4F8F6),
                  child: ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      if (state.error != null) _Message(state.error!),
                      if (invoice.voidReason.isNotEmpty)
                        _Message('Cancellation reason: ${invoice.voidReason}'),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final customer = _InvoiceDetailCard(
                            title: 'Customer & site',
                            icon: Icons.location_on_outlined,
                            children: [
                              Text(draft.customerName, style: AppText.h2),
                              const SizedBox(height: 6),
                              if (draft.customerPhone.isNotEmpty)
                                SelectableText(
                                  draft.customerPhone,
                                  style: AppText.body,
                                ),
                              if (draft.customerAddress.isNotEmpty)
                                Text(
                                  draft.customerAddress,
                                  style: AppText.body,
                                ),
                              if (draft.workSummary.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final label
                                        in draft.categories.isEmpty
                                            ? [draft.workSummary]
                                            : draft.categories)
                                      _InvoiceDetailBadge(label: label),
                                  ],
                                ),
                              ],
                              if (draft.quotationReference.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'Quotation: ${draft.quotationReference}',
                                  style: AppText.bodySmall,
                                ),
                              ],
                              if (draft.quotationAttachment
                                  case final attachment?) ...[
                                const SizedBox(height: 8),
                                Text(attachment.name, style: AppText.bodySmall),
                                OutlinedButton.icon(
                                  icon: const Icon(
                                    Icons.picture_as_pdf_outlined,
                                  ),
                                  label: const Text('View quotation PDF'),
                                  onPressed: () {
                                    final cubit = context.read<InvoiceCubit>();
                                    _showPdfDocument(
                                      context,
                                      title: attachment.name,
                                      fileName: attachment.name,
                                      load: () => cubit.loadQuotation(
                                        invoice.id,
                                        attachment.size,
                                      ),
                                    );
                                  },
                                ),
                              ],
                              const SizedBox(height: 12),
                              const Divider(),
                              const SizedBox(height: 10),
                              Text(
                                'Issued by ${draft.issuerName}',
                                style: AppText.bodySmall,
                              ),
                              if (draft.issuerContact.isNotEmpty)
                                Text(
                                  draft.issuerContact,
                                  style: AppText.bodySmall,
                                ),
                            ],
                          );
                          final summary = _InvoiceDetailCard(
                            title: 'Payment summary',
                            icon: Icons.account_balance_wallet_outlined,
                            children: [
                              _InvoiceAmountRow(
                                'Subtotal',
                                draft.subtotalMinor,
                              ),
                              _InvoiceAmountRow(
                                'Discount',
                                -draft.discountMinor,
                              ),
                              _InvoiceAmountRow('Tax', draft.taxMinor),
                              const Divider(),
                              _InvoiceAmountRow(
                                'Invoice total',
                                draft.totalMinor,
                                emphasized: true,
                              ),
                              _InvoiceAmountRow('Paid', invoice.paidMinor),
                              const SizedBox(height: 6),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: _tint,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  child: _InvoiceAmountRow(
                                    invoice.status == 'void'
                                        ? 'Cancelled amount'
                                        : 'Balance due',
                                    invoice.balanceMinor,
                                    emphasized: true,
                                  ),
                                ),
                              ),
                            ],
                          );
                          if (constraints.maxWidth < 610) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                customer,
                                const SizedBox(height: 12),
                                summary,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 6, child: customer),
                              const SizedBox(width: 12),
                              Expanded(flex: 5, child: summary),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      if (invoice.milestones.isNotEmpty) ...[
                        _InvoiceDetailCard(
                          title: 'Milestone schedule',
                          icon: Icons.event_note_outlined,
                          children: [
                            for (final (index, row)
                                in invoice.milestones.indexed) ...[
                              if (index > 0) const Divider(height: 18),
                              _InvoiceAmountRow(
                                'Milestone ${index + 1} (${row.percent}%)',
                                row.amountMinor,
                              ),
                              Text(
                                [
                                  if (row.dueDate case final date?)
                                    'Due $date'
                                  else if (row.balanceMinor > 0)
                                    index == activeMilestoneIndex
                                        ? 'Due date not set'
                                        : 'Waiting for previous milestone',
                                  row.balanceMinor == 0
                                      ? 'Paid'
                                      : '${invoiceMoney(row.balanceMinor)} remaining',
                                ].join(' · '),
                                style: AppText.bodySmall,
                              ),
                              if (invoice.status != 'void' &&
                                  index > 0 &&
                                  index == activeMilestoneIndex &&
                                  row.dueDate == null)
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.event_outlined),
                                  label: Text(
                                    'Set milestone ${index + 1} due date',
                                  ),
                                  onPressed: state.busy
                                      ? null
                                      : () async {
                                          final firstDate = DateTime.parse(
                                            invoice.lastMilestonePaymentDate ??
                                                draft.invoiceDate,
                                          );
                                          final due = await showDatePicker(
                                            context: context,
                                            initialDate: firstDate,
                                            firstDate: firstDate,
                                            lastDate: DateTime(9999, 12, 31),
                                          );
                                          if (due == null || !context.mounted) {
                                            return;
                                          }
                                          await context
                                              .read<InvoiceCubit>()
                                              .scheduleMilestone(
                                                invoice.id,
                                                index + 1,
                                                _date(due),
                                              );
                                        },
                                ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (termMilestones.isNotEmpty) ...[
                        _InvoiceDetailCard(
                          title: 'Milestone schedule',
                          icon: Icons.event_note_outlined,
                          children: [
                            Text(
                              'From the original payment terms',
                              style: AppText.bodySmall,
                            ),
                            for (final (index, row)
                                in termMilestones.indexed) ...[
                              const Divider(height: 18),
                              _InvoiceAmountRow(
                                'Milestone ${index + 1} (${row.percent}%)',
                                row.amountMinor,
                              ),
                              Text(row.trigger, style: AppText.bodySmall),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      _InvoiceDetailCard(
                        title: 'Items & specifications',
                        icon: Icons.list_alt_outlined,
                        children: [
                          for (final (index, item) in draft.items.indexed) ...[
                            if (index > 0) const Divider(height: 20),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.description,
                                        style: AppText.body,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${NumberFormat('0.###').format(item.quantityMilli / 1000)} ${item.unit == 'pcs' ? '' : '${item.unit} '}x ${invoiceMoney(item.rateMinor)}',
                                        style: AppText.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    invoiceMoney(item.amountMinor),
                                    textAlign: TextAlign.end,
                                    style: AppText.h3,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                      if (draft.notes.isNotEmpty || draft.terms.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _InvoiceDetailCard(
                          title: 'Notes & terms',
                          icon: Icons.description_outlined,
                          children: [
                            if (draft.notes.isNotEmpty) ...[
                              const Text('Notes', style: AppText.h3),
                              const SizedBox(height: 4),
                              Text(draft.notes, style: AppText.body),
                            ],
                            if (draft.terms.isNotEmpty) ...[
                              if (draft.notes.isNotEmpty)
                                const SizedBox(height: 12),
                              const Text('Payment terms', style: AppText.h3),
                              const SizedBox(height: 4),
                              Text(draft.terms, style: AppText.body),
                            ],
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      _InvoiceDetailCard(
                        title: 'Customer response',
                        icon: Icons.chat_bubble_outline,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _InvoiceDetailBadge(
                              label: switch (invoice.customerResponse) {
                                'accepted' => 'Accepted',
                                'rejected' => 'Rejected',
                                _ => 'Awaiting response',
                              },
                            ),
                          ),
                          if (invoice.status != 'void') ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                for (final response in ['accepted', 'rejected'])
                                  OutlinedButton.icon(
                                    onPressed:
                                        state.busy ||
                                            invoice.customerResponse == response
                                        ? null
                                        : () => context
                                              .read<InvoiceCubit>()
                                              .respond(invoice.id, response),
                                    icon: Icon(
                                      response == 'accepted'
                                          ? Icons.check
                                          : Icons.close,
                                      size: 16,
                                    ),
                                    label: Text(
                                      response == 'accepted'
                                          ? 'Record acceptance'
                                          : 'Record rejection',
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      _InvoiceDetailCard(
                        title: 'Complete history',
                        icon: Icons.history,
                        children: [
                          if (state.eventsLoading)
                            const LinearProgressIndicator(),
                          if (state.eventsError != null)
                            _Message(state.eventsError!),
                          for (final (index, event)
                              in state.events.reversed.indexed) ...[
                            if (index > 0) const Divider(height: 20),
                            _InvoiceHistoryEntry(event: event),
                            if (event.receipt != null)
                              TextButton.icon(
                                onPressed: () => _showPaymentReceipt(
                                  context,
                                  invoice,
                                  event,
                                ),
                                icon: const Icon(Icons.picture_as_pdf_outlined),
                                label: const Text('Payment receipt PDF'),
                              ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            [
                              'Created by ${invoice.createdByName}',
                              if (invoice.createdAt case final created?)
                                DateFormat('d MMM yyyy, h:mm a')
                                    .format(created.toLocal()),
                            ].join(' • '),
                            style: AppText.bodySmall,
                          ),
                        ],
                      ),
                    ],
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
                    if (invoice.canEdit)
                      OutlinedButton.icon(
                        onPressed: state.busy || state.records.fromCache
                            ? null
                            : () => showDialog<void>(
                                context: context,
                                barrierDismissible: false,
                                builder: (_) => BlocProvider.value(
                                  value: context.read<InvoiceCubit>(),
                                  child: _InvoiceForm(original: invoice),
                                ),
                              ),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit invoice'),
                      ),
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
                            : () async {
                                final payment = await showDialog<InvoiceEvent>(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (_) => BlocProvider.value(
                                    value: context.read<InvoiceCubit>(),
                                    child: _PaymentForm(invoice: invoice),
                                  ),
                                );
                                if (context.mounted &&
                                    payment?.receipt != null) {
                                  await _showPaymentReceipt(
                                    context,
                                    invoice,
                                    payment!,
                                  );
                                }
                              },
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

class _InvoiceDetailHeader extends StatelessWidget {
  const _InvoiceDetailHeader({required this.invoice, required this.onClose});

  final OfficeInvoice invoice;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final draft = invoice.details;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF16382E), Color(0xFF24634C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 8, right: 12),
              child: Icon(
                Icons.receipt_long_outlined,
                color: Color(0xFFB8F0D1),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ISSUED INVOICE',
                    style: TextStyle(
                      color: Color(0xFFB8F0D1),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    invoice.number,
                    style: AppText.h2.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      _InvoiceDetailBadge(
                        label: invoice.statusOn(DateTime.now()),
                      ),
                      _InvoiceDetailBadge(
                        label: 'Issued ${draft.invoiceDate}',
                        onDark: true,
                      ),
                      if (invoice.activeDueDate case final due?)
                        _InvoiceDetailBadge(label: 'Due $due', onDark: true),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onClose,
              tooltip: 'Close invoice',
              icon: const Icon(Icons.close, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceDetailBadge extends StatelessWidget {
  const _InvoiceDetailBadge({required this.label, this.onDark = false});

  final String label;
  final bool onDark;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: onDark ? const Color(0x267DCEAA) : _tint,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Text(
        label,
        style: AppText.bodySmall.copyWith(
          color: onDark ? Colors.white : const Color(0xFF20533D),
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _InvoiceDetailCard extends StatelessWidget {
  const _InvoiceDetailCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFDDE9E2)),
      borderRadius: BorderRadius.circular(14),
    ),
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: _tint,
              child: Icon(icon, size: 16, color: _green),
            ),
            const SizedBox(width: 9),
            Expanded(child: Text(title, style: AppText.h3)),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}

class _InvoiceAmountRow extends StatelessWidget {
  const _InvoiceAmountRow(this.label, this.amount, {this.emphasized = false});

  final String label;
  final int amount;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized ? AppText.h3 : AppText.body;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              invoiceMoney(amount),
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceHistoryEntry extends StatelessWidget {
  const _InvoiceHistoryEntry({required this.event});

  final InvoiceEvent event;

  @override
  Widget build(BuildContext context) {
    final (icon, title) = switch (event.type) {
      'payment' => (
        Icons.payments_outlined,
        '${invoiceMoney(event.amountMinor)} • ${event.method.replaceAll('_', ' ')}',
      ),
      'accepted' => (Icons.check_circle_outline, 'Customer accepted'),
      'rejected' => (Icons.highlight_off, 'Customer rejected'),
      'void' => (Icons.cancel_outlined, 'Invoice cancelled'),
      'edited' => (Icons.edit_outlined, 'Invoice edited'),
      'milestone_due_date_set' => (
        Icons.event_outlined,
        'Milestone due date set',
      ),
      _ => (Icons.receipt_long_outlined, 'Invoice issued'),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _green, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.h3),
              const SizedBox(height: 4),
              SelectableText(
                [
                  if (event.paymentDate.isNotEmpty)
                    'Payment date ${event.paymentDate}',
                  if (event.reference.isNotEmpty)
                    'Reference ${event.reference}',
                  if (event.note.isNotEmpty) event.note,
                  [
                    if (event.createdAt case final created?)
                      DateFormat('d MMM yyyy, h:mm a').format(created.toLocal())
                    else
                      'Pending',
                    event.actorName,
                  ].join(' • '),
                ].join('\n'),
                style: AppText.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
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
  DateTime get earliestPaymentDate => DateTime.parse(
    widget.invoice.lastMilestonePaymentDate ??
        widget.invoice.details.invoiceDate,
  );
  String method = 'bank_transfer';
  @override
  void initState() {
    super.initState();
    if (paymentDate.isBefore(earliestPaymentDate)) {
      paymentDate = earliestPaymentDate;
    }
    if (widget.invoice.nextMilestone case final milestone?) {
      amount.text = (milestone.balanceMinor / 100).toStringAsFixed(2);
    }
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
                  if (widget.invoice.nextMilestone case final milestone?)
                    Text(
                      'Current milestone: ${milestone.percent}% · ${invoiceMoney(milestone.balanceMinor)} due',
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
                              firstDate: earliestPaymentDate,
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
                    final payment = await context.read<InvoiceCubit>().pay(
                      invoiceId: widget.invoice.id,
                      amountMinor: parseInvoiceDecimal(amount.text, 2)!,
                      paymentDate: _date(paymentDate),
                      method: method,
                      reference: reference.text.trim(),
                      note: note.text.trim(),
                    );
                    if (payment != null && context.mounted) {
                      Navigator.pop(context, payment);
                    }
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

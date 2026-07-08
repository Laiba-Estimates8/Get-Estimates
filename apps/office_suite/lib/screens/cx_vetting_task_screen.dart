import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:office_suite/models/task_model.dart';
import 'package:office_suite/models/vetting_request_model.dart';
import 'package:office_suite/services/tasks_service.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/finance_service.dart';
import 'package:office_suite/services/vetting_pricing_service.dart';
import 'package:office_suite/services/vetting_requests_service.dart';
import 'package:office_suite/models/finance_transaction_model.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/widgets/animated_card.dart';

const _kCxColor = Color(0xFF0284C7); // info blue — CX brand accent

class CxVettingTaskScreen extends StatefulWidget {
  const CxVettingTaskScreen({super.key});

  @override
  State<CxVettingTaskScreen> createState() => _CxVettingTaskScreenState();
}

class _CxVettingTaskScreenState extends State<CxVettingTaskScreen> {
  final _tasksService = TasksService();
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: adaptivePagePadding(context),
              vertical: 16,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _kCxColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.fact_check_outlined,
                    color: _kCxColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Vetting Requests', style: AppText.h3),
                      Text(
                        'Create & track vetting tasks',
                        style: AppText.bodySmall,
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _showCreateDialog(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New Request'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _kCxColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Task list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _tasksService.getTasksStream(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final tasks =
                    (snap.data?.docs ?? [])
                        .map(TaskModel.fromFirestore)
                        .where(
                          (t) =>
                              t.taskType == TaskType.vetting &&
                              t.createdByRole == 'CX',
                        )
                        .toList()
                      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                if (tasks.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.fact_check_outlined,
                          size: 56,
                          color: AppColors.textHint.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No vetting requests yet',
                          style: AppText.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tap "New Request" to create one.',
                          style: AppText.bodySmall,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.all(adaptivePagePadding(context)),
                  itemCount: tasks.length,
                  itemBuilder: (context, i) => _VettingTaskCard(task: tasks[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    final uid = _authService.currentUser?.uid ?? '';
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _CreateVettingDialog(tasksService: _tasksService, createdById: uid),
    );
  }
}

// ─── Create Dialog ────────────────────────────────────────────────────────────

class _CreateVettingDialog extends StatefulWidget {
  const _CreateVettingDialog({
    required this.tasksService,
    required this.createdById,
  });
  final TasksService tasksService;
  final String createdById;

  @override
  State<_CreateVettingDialog> createState() => _CreateVettingDialogState();
}

class _CreateVettingDialogState extends State<_CreateVettingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _discountCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();
  final _pricingService = VettingPricingService();
  final _vettingRequestsService = VettingRequestsService();
  final _financeService = FinanceService();

  DateTime? _availDate;
  TimeOfDay? _fromTime;
  TimeOfDay? _tillTime;
  bool _saving = false;
  bool _loadingCharges = true;
  Map<String, double> _categoryCharges = {};
  Map<String, int> _quantities = {};

  final _fmt = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    _loadCharges();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _discountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double _grossTotal() => _quantities.entries.fold<double>(0, (acc, entry) {
    final rate = _categoryCharges[entry.key] ?? 0;
    return acc + (rate * entry.value);
  });

  double _discountAmount() {
    final raw = double.tryParse(_discountCtrl.text.trim()) ?? 0;
    if (raw <= 0) return 0;
    final gross = _grossTotal();
    if (raw > gross) return gross;
    return raw;
  }

  double _netPayable() =>
      (_grossTotal() - _discountAmount()).clamp(0, double.infinity);

  Future<void> _loadCharges() async {
    try {
      final charges = await _pricingService.getCharges();
      final quantities = <String, int>{};
      for (final key in charges.keys) {
        quantities[key] = 0;
      }
      if (!mounted) return;
      setState(() {
        _categoryCharges = charges;
        _quantities = quantities;
        _loadingCharges = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _categoryCharges = VettingPricingService.defaultCharges;
        _quantities = {
          for (final key in VettingPricingService.defaultCharges.keys) key: 0,
        };
        _loadingCharges = false;
      });
    }
  }

  String _fmtTime(TimeOfDay? t) {
    if (t == null) return '';
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _availDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(
          ctx,
        ).copyWith(colorScheme: const ColorScheme.light(primary: _kCxColor)),
        child: child!,
      ),
    );
    if (d != null) setState(() => _availDate = d);
  }

  Future<void> _pickTime(bool isFrom) async {
    final t = await showTimePicker(
      context: context,
      initialTime: isFrom
          ? (_fromTime ?? const TimeOfDay(hour: 9, minute: 0))
          : (_tillTime ?? const TimeOfDay(hour: 17, minute: 0)),
      builder: (ctx, child) => Theme(
        data: Theme.of(
          ctx,
        ).copyWith(colorScheme: const ColorScheme.light(primary: _kCxColor)),
        child: child!,
      ),
    );
    if (t != null) {
      setState(() => isFrom ? _fromTime = t : _tillTime = t);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_loadingCharges) {
      _showSnack('Please wait for charges to load.');
      return;
    }
    if (_availDate == null) {
      _showSnack('Please select date of availability.');
      return;
    }
    if (_fromTime == null || _tillTime == null) {
      _showSnack('Please select availability time (From & Till).');
      return;
    }
    final hasAnyQty = _quantities.values.any((q) => q > 0);
    if (!hasAnyQty) {
      _showSnack('Please add quantity in at least one category.');
      return;
    }

    final grossTotal = _grossTotal();
    final discount = _discountAmount();
    final netPayable = _netPayable();

    setState(() => _saving = true);
    try {
      final receiptNo =
          'VTR-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
      final req = VettingRequestModel(
        id: '',
        status: TaskStatus.pending,
        clientName: _nameCtrl.text.trim(),
        clientPhone: _phoneCtrl.text.trim(),
        siteAddress: _addressCtrl.text.trim(),
        availabilityDate: _availDate!,
        availabilityFrom: _fmtTime(_fromTime),
        availabilityTill: _fmtTime(_tillTime),
        vettingCharges: netPayable,
        grossAmount: grossTotal,
        discountAmount: discount,
        netPayable: netPayable,
        receiptNumber: receiptNo,
        categoryCharges: _categoryCharges,
        categoryQuantities: _quantities,
        vettingNote: _notesCtrl.text.trim().isEmpty
            ? null
            : _notesCtrl.text.trim(),
        createdBy: widget.createdById,
        createdAt: DateTime.now(),
      );
      final reqId = await _vettingRequestsService.createVettingRequest(req);

      final taskId = await widget.tasksService.createVettingTask(
        createdById: widget.createdById,
        clientName: _nameCtrl.text.trim(),
        clientPhone: _phoneCtrl.text.trim(),
        siteAddress: _addressCtrl.text.trim(),
        availabilityDate: _availDate!,
        availabilityFrom: _fmtTime(_fromTime),
        availabilityTill: _fmtTime(_tillTime),
        vettingCharges: netPayable,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      final createdByName = (AuthService().currentUser?.email ?? '')
          .split('@')
          .first;
      await _financeService.addTransaction(
        type: FinanceTxType.incoming,
        category: FinanceCategory.vettingService,
        concernName: _nameCtrl.text.trim(),
        amount: netPayable,
        remarks: 'Due payment for vetting request ($receiptNo)',
        createdBy: widget.createdById,
        createdByName: createdByName,
        paymentStatus: FinancePaymentStatus.due,
      );
      await _vettingRequestsService.updateVettingRequest(reqId, {
        'taskId': taskId,
        'receiptNumber': receiptNo,
      });
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _VettingReceiptDialog(
          receiptNumber: receiptNo,
          requestId: reqId,
          customerName: _nameCtrl.text.trim(),
          customerPhone: _phoneCtrl.text.trim(),
          grossAmount: grossTotal,
          discountAmount: discount,
          netPayable: netPayable,
          categoryQuantities: _quantities,
          categoryCharges: _categoryCharges,
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) Navigator.of(context).pop();
      _showSnack(
        'Vetting request, receipt, and due payment created.',
        ok: true,
      );
    } catch (e) {
      setState(() => _saving = false);
      _showSnack('Error: $e');
    }
  }

  void _showSnack(String msg, {bool ok = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: isMobile
          ? const EdgeInsets.all(12)
          : const EdgeInsets.symmetric(horizontal: 120, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Dialog header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              decoration: const BoxDecoration(
                color: _kCxColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.fact_check_outlined,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'New Vetting Request',
                      style: AppText.h3.copyWith(color: Colors.white),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Form body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Field(
                        label: 'Full Name',
                        icon: Icons.person_outline,
                        controller: _nameCtrl,
                        hint: 'John Smith',
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      _Field(
                        label: 'Phone Number',
                        icon: Icons.phone_outlined,
                        controller: _phoneCtrl,
                        hint: '+92 300 000 0000',
                        keyboardType: TextInputType.phone,
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      _Field(
                        label: 'Site Address',
                        icon: Icons.location_on_outlined,
                        controller: _addressCtrl,
                        hint: 'Plot No, Block, Sector, Area',
                        maxLines: 2,
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),

                      // Date of Availability
                      _FormLabel(label: 'Date of Availability'),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: _pickDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _availDate != null
                                    ? _fmt.format(_availDate!)
                                    : 'dd/mm/yyyy',
                                style: AppText.body.copyWith(
                                  color: _availDate != null
                                      ? AppColors.textPrimary
                                      : AppColors.textHint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Time From / Till
                      _FormLabel(label: 'Time of Availability'),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: _TimePicker(
                              label: 'From',
                              time: _fromTime,
                              onTap: () => _pickTime(true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _TimePicker(
                              label: 'Till',
                              time: _tillTime,
                              onTap: () => _pickTime(false),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      _FormLabel(label: 'Vetting Categories'),
                      const SizedBox(height: 6),
                      _CategoryQtySection(
                        loading: _loadingCharges,
                        quantities: _quantities,
                        charges: _categoryCharges,
                        onChanged: (category, qty) {
                          setState(() => _quantities[category] = qty);
                        },
                      ),
                      const SizedBox(height: 12),
                      _Field(
                        label: 'Discount (PKR)',
                        icon: Icons.discount_outlined,
                        controller: _discountCtrl,
                        hint: '0',
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return null;
                          final n = double.tryParse(v.trim());
                          if (n == null || n < 0) return 'Invalid discount';
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      _TotalChargesTile(
                        quantities: _quantities,
                        charges: _categoryCharges,
                        discountAmount: _discountAmount(),
                      ),
                      const SizedBox(height: 14),

                      // Notes
                      _Field(
                        label: 'Note',
                        icon: Icons.notes_outlined,
                        controller: _notesCtrl,
                        hint: 'How was the quality, installation…',
                        maxLines: 3,
                      ),
                      const SizedBox(height: 20),

                      // Submit button
                      FilledButton(
                        onPressed: _saving ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: _kCxColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Submit',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Vetting Task Card (list item) ────────────────────────────────────────────

class _VettingTaskCard extends StatelessWidget {
  const _VettingTaskCard({required this.task});
  final TaskModel task;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd MMM yyyy');
    final fmtNum = NumberFormat('#,##0', 'en_US');
    final statusColor = _statusColor(task.status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: HoverCard(
        padding: const EdgeInsets.all(16),
        onTap: () => _showDetail(context),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _kCxColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.fact_check_outlined,
                color: _kCxColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          task.clientName ?? '—',
                          style: AppText.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _StatusChip(status: task.status, color: statusColor),
                    ],
                  ),
                  const SizedBox(height: 3),
                  if (task.clientPhone != null)
                    _InfoRow(
                      icon: Icons.phone_outlined,
                      text: task.clientPhone!,
                    ),
                  if (task.siteAddress != null)
                    _InfoRow(
                      icon: Icons.location_on_outlined,
                      text: task.siteAddress!,
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (task.vettingCharges != null)
                        _Chip(
                          label: 'PKR ${fmtNum.format(task.vettingCharges!)}',
                          icon: Icons.payments_outlined,
                          color: AppColors.success,
                        ),
                      const SizedBox(width: 8),
                      if (task.availabilityDate != null)
                        _Chip(
                          label: fmt.format(task.availabilityDate!),
                          icon: Icons.calendar_today_outlined,
                          color: _kCxColor,
                        ),
                      const Spacer(),
                      if (task.assignedTo.isEmpty)
                        const _Chip(
                          label: 'Unassigned',
                          icon: Icons.person_off_outlined,
                          color: AppColors.warning,
                        )
                      else
                        _Chip(
                          label: 'Assigned',
                          icon: Icons.person_outlined,
                          color: AppColors.success,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _VettingDetailDialog(task: task),
    );
  }

  Color _statusColor(String s) => switch (s) {
    TaskStatus.completed => AppColors.success,
    TaskStatus.inProgress => AppColors.info,
    _ => AppColors.warning,
  };
}

// ─── Vetting Detail Dialog ────────────────────────────────────────────────────

class _VettingDetailDialog extends StatelessWidget {
  const _VettingDetailDialog({required this.task});
  final TaskModel task;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd MMM yyyy');
    final fmtNum = NumberFormat('#,##0', 'en_US');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 100, vertical: 60),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              decoration: const BoxDecoration(
                color: _kCxColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.fact_check_outlined,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Vetting Request',
                      style: AppText.h3.copyWith(color: Colors.white),
                    ),
                  ),
                  _StatusChip(
                    status: task.status,
                    color: Colors.white,
                    textColor: _kCxColor,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Content
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DetailRow(
                    icon: Icons.person_outline,
                    label: 'Full Name',
                    value: task.clientName ?? '—',
                  ),
                  _DetailRow(
                    icon: Icons.phone_outlined,
                    label: 'Phone Number',
                    value: task.clientPhone ?? '—',
                  ),
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Site Address',
                    value: task.siteAddress ?? '—',
                  ),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date of Availability',
                    value: task.availabilityDate != null
                        ? fmt.format(task.availabilityDate!)
                        : '—',
                  ),
                  _DetailRow(
                    icon: Icons.access_time_outlined,
                    label: 'Time of Availability',
                    value:
                        (task.availabilityFrom != null &&
                            task.availabilityTill != null)
                        ? '${task.availabilityFrom}  →  ${task.availabilityTill}'
                        : '—',
                  ),
                  _DetailRow(
                    icon: Icons.payments_outlined,
                    label: 'Vetting Charges',
                    value: task.vettingCharges != null
                        ? 'PKR ${fmtNum.format(task.vettingCharges!)}'
                        : '—',
                    valueColor: AppColors.success,
                  ),
                  if (task.vettingNote != null && task.vettingNote!.isNotEmpty)
                    _DetailRow(
                      icon: Icons.notes_outlined,
                      label: 'Note',
                      value: task.vettingNote!,
                    ),
                  const Divider(height: 24),
                  _DetailRow(
                    icon: Icons.person_pin_outlined,
                    label: 'Assigned FSE',
                    value: task.assignedTo.isEmpty
                        ? 'Pending assignment by Sales Manager'
                        : task.assignedTo,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Reusable small widgets ───────────────────────────────────────────────────

class _FormLabel extends StatelessWidget {
  const _FormLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: AppText.bodySmall.copyWith(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.icon,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
    this.onChanged,
  });
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormLabel(label: label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 18, color: AppColors.textSecondary),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _kCxColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimePicker extends StatelessWidget {
  const _TimePicker({
    required this.label,
    required this.time,
    required this.onTap,
  });
  final String label;
  final TimeOfDay? time;
  final VoidCallback onTap;

  String _fmt(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.background,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.access_time_outlined,
              size: 16,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              time != null ? _fmt(time!) : label,
              style: AppText.body.copyWith(
                color: time != null
                    ? AppColors.textPrimary
                    : AppColors.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryQtySection extends StatelessWidget {
  const _CategoryQtySection({
    required this.loading,
    required this.quantities,
    required this.charges,
    required this.onChanged,
  });

  final bool loading;
  final Map<String, int> quantities;
  final Map<String, double> charges;
  final void Function(String category, int qty) onChanged;

  @override
  Widget build(BuildContext context) {
    final moneyFmt = NumberFormat('#,##0', 'en_US');
    if (loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: charges.entries.map((entry) {
          final category = entry.key;
          final rate = entry.value;
          final qty = quantities[category] ?? 0;
          final lineTotal = rate * qty;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category,
                        style: AppText.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'PKR ${moneyFmt.format(rate)} each',
                        style: AppText.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: qty == 0
                      ? null
                      : () => onChanged(category, qty - 1),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                SizedBox(
                  width: 24,
                  child: Text(
                    '$qty',
                    textAlign: TextAlign.center,
                    style: AppText.body,
                  ),
                ),
                IconButton(
                  onPressed: () => onChanged(category, qty + 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                SizedBox(
                  width: 100,
                  child: Text(
                    'PKR ${moneyFmt.format(lineTotal)}',
                    textAlign: TextAlign.right,
                    style: AppText.bodySmall.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TotalChargesTile extends StatelessWidget {
  const _TotalChargesTile({
    required this.quantities,
    required this.charges,
    required this.discountAmount,
  });

  final Map<String, int> quantities;
  final Map<String, double> charges;
  final double discountAmount;

  @override
  Widget build(BuildContext context) {
    final moneyFmt = NumberFormat('#,##0', 'en_US');
    final gross = quantities.entries.fold<double>(0, (acc, entry) {
      return acc + ((charges[entry.key] ?? 0) * entry.value);
    });
    final discount = discountAmount > gross ? gross : discountAmount;
    final net = (gross - discount).clamp(0, double.infinity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                color: AppColors.success,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Charges Summary',
                style: AppText.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _ReceiptLine(label: 'Gross', value: 'PKR ${moneyFmt.format(gross)}'),
          _ReceiptLine(
            label: 'Discount',
            value: 'PKR ${moneyFmt.format(discount)}',
          ),
          const Divider(height: 10),
          _ReceiptLine(
            label: 'Total Vetting Charges',
            value: 'PKR ${moneyFmt.format(net)}',
            valueColor: AppColors.success,
            bold: true,
          ),
        ],
      ),
    );
  }
}

class _VettingReceiptDialog extends StatefulWidget {
  const _VettingReceiptDialog({
    required this.receiptNumber,
    required this.requestId,
    required this.customerName,
    required this.customerPhone,
    required this.grossAmount,
    required this.discountAmount,
    required this.netPayable,
    required this.categoryQuantities,
    required this.categoryCharges,
    required this.createdAt,
  });

  final String receiptNumber;
  final String requestId;
  final String customerName;
  final String customerPhone;
  final double grossAmount;
  final double discountAmount;
  final double netPayable;
  final Map<String, int> categoryQuantities;
  final Map<String, double> categoryCharges;
  final DateTime createdAt;

  @override
  State<_VettingReceiptDialog> createState() => _VettingReceiptDialogState();
}

class _VettingReceiptDialogState extends State<_VettingReceiptDialog> {
  final _emailCtrl = TextEditingController();
  bool _sending = false;
  bool _downloading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<Uint8List> _buildReceiptPdfBytes() async {
    final pdf = pw.Document();
    final money = NumberFormat('#,##0', 'en_US');
    final dateFmt = DateFormat('dd MMM yyyy, hh:mm a');
    final rows = widget.categoryQuantities.entries
        .where((e) => e.value > 0)
        .map((e) {
          final rate = widget.categoryCharges[e.key] ?? 0;
          return <String>[
            e.key,
            '${e.value}',
            'PKR ${money.format(rate)}',
            'PKR ${money.format(rate * e.value)}',
          ];
        })
        .toList();

    pdf.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text(
            'Vetting Receipt',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Receipt #: ${widget.receiptNumber}'),
          pw.Text('Date: ${dateFmt.format(widget.createdAt)}'),
          pw.SizedBox(height: 10),
          pw.Text('Homeowner: ${widget.customerName}'),
          pw.Text('Phone: ${widget.customerPhone}'),
          pw.SizedBox(height: 12),
          if (rows.isNotEmpty)
            pw.TableHelper.fromTextArray(
              headers: const ['Category', 'Qty', 'Rate', 'Line Total'],
              data: rows,
            ),
          pw.SizedBox(height: 10),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Gross: PKR ${money.format(widget.grossAmount)}'),
                pw.Text('Discount: PKR ${money.format(widget.discountAmount)}'),
                pw.Text(
                  'Net Payable: PKR ${money.format(widget.netPayable)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text('Finance note: Due payment transaction created.'),
        ],
      ),
    );

    return pdf.save();
  }

  Future<void> _sendReceiptEmail() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter valid email')));
      return;
    }
    setState(() => _sending = true);
    try {
      await FirebaseFirestore.instance.collection('receipt_email_queue').add({
        'type': 'vetting_receipt',
        'requestId': widget.requestId,
        'receiptNumber': widget.receiptNumber,
        'toEmail': email,
        'customerName': widget.customerName,
        'customerPhone': widget.customerPhone,
        'grossAmount': widget.grossAmount,
        'discountAmount': widget.discountAmount,
        'netPayable': widget.netPayable,
        'status': 'queued',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance
          .collection('vetting_requests')
          .doc(widget.requestId)
          .set({'receiptEmail': email}, SetOptions(merge: true));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Receipt queued to send: $email'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to queue email: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _downloadReceipt() async {
    setState(() => _downloading = true);
    try {
      final bytes = await _buildReceiptPdfBytes();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Download failed: $e')));
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat('#,##0', 'en_US');
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Vetting Receipt Generated', style: AppText.h3),
              const SizedBox(height: 6),
              Text(
                'Receipt #: ${widget.receiptNumber}',
                style: AppText.bodySmall,
              ),
              const SizedBox(height: 10),
              _ReceiptLine(label: 'Homeowner', value: widget.customerName),
              _ReceiptLine(label: 'Phone', value: widget.customerPhone),
              _ReceiptLine(
                label: 'Gross',
                value: 'PKR ${money.format(widget.grossAmount)}',
              ),
              _ReceiptLine(
                label: 'Discount',
                value: 'PKR ${money.format(widget.discountAmount)}',
              ),
              _ReceiptLine(
                label: 'Net Payable',
                value: 'PKR ${money.format(widget.netPayable)}',
                valueColor: AppColors.success,
                bold: true,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                decoration: const InputDecoration(
                  labelText: 'Homeowner email for receipt',
                  hintText: 'name@example.com',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _downloading ? null : _downloadReceipt,
                      icon: _downloading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_outlined, size: 16),
                      label: const Text('Download Receipt'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _sending ? null : _sendReceiptEmail,
                      icon: _sending
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_outlined, size: 16),
                      label: const Text('Send Email'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.bodySmall)),
          Text(
            value,
            style: AppText.bodySmall.copyWith(
              color: valueColor,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.status,
    required this.color,
    this.textColor,
  });
  final String status;
  final Color color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: (textColor == null)
            ? color.withValues(alpha: 0.12)
            : color.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor ?? color,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              text,
              style: AppText.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.icon, required this.color});
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _kCxColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: _kCxColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppText.body.copyWith(
                    fontWeight: FontWeight.w500,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/models/finance_transaction_model.dart';
import 'package:office_suite/services/finance_service.dart';
import 'package:office_suite/theme/app_theme.dart';

final _moneyFmt = NumberFormat('#,##0', 'en_US');
final _dFmt = DateFormat('dd MMM yyyy');

class FinancePaymentsTrackerScreen extends StatefulWidget {
  const FinancePaymentsTrackerScreen({super.key});

  @override
  State<FinancePaymentsTrackerScreen> createState() =>
      _FinancePaymentsTrackerScreenState();
}

class _FinancePaymentsTrackerScreenState
    extends State<FinancePaymentsTrackerScreen>
    with SingleTickerProviderStateMixin {
  final _svc = FinanceService();
  late TabController _tab;
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  bool _inDateRange(DateTime d) {
    final afterFrom = _fromDate == null || !d.isBefore(_fromDate!);
    final beforeTo =
        _toDate == null ||
        !d.isAfter(
          DateTime(_toDate!.year, _toDate!.month, _toDate!.day, 23, 59, 59),
        );
    return afterFrom && beforeTo;
  }

  Future<void> _pickFrom() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _fromDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _fromDate = d);
  }

  Future<void> _pickTo() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _toDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _toDate = d);
  }

  Future<void> _markPaid(FinanceTransactionModel txn) async {
    await _svc.updateTransaction(txn.id, {
      'paymentStatus': FinancePaymentStatus.paid,
      'paidAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Marked as Paid'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Payments Tracker'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: 'Due'),
            Tab(text: 'Paid'),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickFrom,
                    icon: const Icon(Icons.calendar_month_outlined, size: 16),
                    label: Text(
                      _fromDate == null
                          ? 'From Date'
                          : _dFmt.format(_fromDate!),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTo,
                    icon: const Icon(Icons.calendar_month_outlined, size: 16),
                    label: Text(
                      _toDate == null ? 'To Date' : _dFmt.format(_toDate!),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() {
                    _fromDate = null;
                    _toDate = null;
                  }),
                  icon: const Icon(Icons.clear),
                  tooltip: 'Clear date filter',
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _svc.getAll(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all =
                    snap.data!.docs
                        .map(FinanceTransactionModel.fromFirestore)
                        .where((t) => _inDateRange(t.createdAt))
                        .toList()
                      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                final due = all
                    .where((t) => t.paymentStatus == FinancePaymentStatus.due)
                    .toList();
                final paid = all
                    .where((t) => t.paymentStatus == FinancePaymentStatus.paid)
                    .toList();

                return TabBarView(
                  controller: _tab,
                  children: [
                    _PaymentList(
                      items: due,
                      onMarkPaid: _markPaid,
                      emptyLabel: 'No due payments in selected dates.',
                    ),
                    _PaymentList(
                      items: paid,
                      onMarkPaid: _markPaid,
                      emptyLabel: 'No paid payments in selected dates.',
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentList extends StatelessWidget {
  const _PaymentList({
    required this.items,
    required this.onMarkPaid,
    required this.emptyLabel,
  });

  final List<FinanceTransactionModel> items;
  final Future<void> Function(FinanceTransactionModel) onMarkPaid;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(child: Text(emptyLabel, style: AppText.bodySmall));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final t = items[i];
        final due = t.paymentStatus == FinancePaymentStatus.due;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: due
                  ? AppColors.warning.withValues(alpha: 0.2)
                  : AppColors.success.withValues(alpha: 0.15),
              child: Icon(
                due ? Icons.pending_actions : Icons.check_circle,
                color: due ? AppColors.warning : AppColors.success,
                size: 18,
              ),
            ),
            title: Text(
              t.concernName,
              style: AppText.body.copyWith(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('${t.category} • ${_dFmt.format(t.createdAt)}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PKR ${_moneyFmt.format(t.amount)}',
                  style: AppText.body.copyWith(
                    color: t.isIncoming ? AppColors.success : AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (due) ...[
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () => onMarkPaid(t),
                    child: const Text('Mark Paid'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

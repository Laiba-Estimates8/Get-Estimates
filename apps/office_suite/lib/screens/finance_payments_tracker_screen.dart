import 'dart:math' as math;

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
    with TickerProviderStateMixin {
  final _svc = FinanceService();
  late final TabController _tab;
  late final AnimationController _entrance;
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (!_tab.indexIsChanging) {
          _entrance.forward(from: 0);
          setState(() {});
        }
      });
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..forward();
  }

  @override
  void dispose() {
    _tab.dispose();
    _entrance.dispose();
    super.dispose();
  }

  bool _inDateRange(DateTime date) {
    final afterFrom = _fromDate == null || !date.isBefore(_fromDate!);
    final beforeTo =
        _toDate == null ||
        !date.isAfter(
          DateTime(_toDate!.year, _toDate!.month, _toDate!.day, 23, 59, 59),
        );
    return afterFrom && beforeTo;
  }

  Future<void> _pickFrom() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _fromDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      setState(() => _fromDate = date);
      _entrance.forward(from: 0);
    }
  }

  Future<void> _pickTo() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _toDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      setState(() => _toDate = date);
      _entrance.forward(from: 0);
    }
  }

  Future<void> _markPaid(FinanceTransactionModel transaction) async {
    await _svc.updateTransaction(transaction.id, {
      'paymentStatus': FinancePaymentStatus.paid,
      'paidAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payment marked as paid'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _clearDates() {
    setState(() {
      _fromDate = null;
      _toDate = null;
    });
    _entrance.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F6F3),
      body: StreamBuilder<QuerySnapshot>(
        stream: _svc.getAll(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _TrackerError(onRetry: () => setState(() {}));
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF257B5E)),
            );
          }
          final all =
              snapshot.data!.docs
                  .map(FinanceTransactionModel.fromFirestore)
                  .where((transaction) => _inDateRange(transaction.createdAt))
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          final due = all
              .where(
                (transaction) =>
                    transaction.paymentStatus == FinancePaymentStatus.due,
              )
              .toList();
          final paid = all
              .where(
                (transaction) =>
                    transaction.paymentStatus == FinancePaymentStatus.paid,
              )
              .toList();
          final dueAmount = due.fold<double>(
            0,
            (total, transaction) => total + transaction.amount,
          );
          final paidAmount = paid.fold<double>(
            0,
            (total, transaction) => total + transaction.amount,
          );

          return FadeTransition(
            opacity: CurvedAnimation(
              parent: _entrance,
              curve: Curves.easeOutCubic,
            ),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                  sliver: SliverToBoxAdapter(
                    child: _TrackerHero(
                      dueCount: due.length,
                      paidCount: paid.length,
                      tab: _tab,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  sliver: SliverToBoxAdapter(
                    child: _TrackerSummary(
                      dueAmount: dueAmount,
                      paidAmount: paidAmount,
                      dueCount: due.length,
                      paidCount: paid.length,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  sliver: SliverToBoxAdapter(
                    child: _DateFilters(
                      fromDate: _fromDate,
                      toDate: _toDate,
                      onPickFrom: _pickFrom,
                      onPickTo: _pickTo,
                      onClear: _clearDates,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 32),
                  sliver: SliverToBoxAdapter(
                    child: AnimatedBuilder(
                      animation: _tab,
                      builder: (context, _) {
                        final showingDue = _tab.index == 0;
                        return _PaymentList(
                          key: ValueKey(
                            '${_tab.index}-${_fromDate ?? ''}-${_toDate ?? ''}',
                          ),
                          items: showingDue ? due : paid,
                          onMarkPaid: _markPaid,
                          due: showingDue,
                          animation: _entrance,
                          hasDateFilter: _fromDate != null || _toDate != null,
                          onClearDates: _clearDates,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TrackerHero extends StatelessWidget {
  const _TrackerHero({
    required this.dueCount,
    required this.paidCount,
    required this.tab,
  });

  final int dueCount;
  final int paidCount;
  final TabController tab;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0C493A), Color(0xFF2F8B69)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33206C52),
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final header = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withValues(alpha: .2)),
                ),
                child: const Icon(
                  Icons.payments_outlined,
                  size: 30,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Payment Tracker',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Track outstanding payments and maintain a clear settlement history',
                    style: TextStyle(color: Color(0xFFD8EEE6), fontSize: 12),
                  ),
                ],
              ),
            ],
          );
          final tabs = Container(
            width: 330,
            height: 54,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: const Color(0xFF093D31).withValues(alpha: .58),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white.withValues(alpha: .15)),
            ),
            child: TabBar(
              controller: tab,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
              ),
              labelColor: const Color(0xFF17634B),
              unselectedLabelColor: const Color(0xFFD4E9E1),
              labelStyle: const TextStyle(fontWeight: FontWeight.w800),
              tabs: [
                Tab(text: 'Due  $dueCount'),
                Tab(text: 'Paid  $paidCount'),
              ],
            ),
          );
          if (constraints.maxWidth < 780) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [header, const SizedBox(height: 18), tabs],
            );
          }
          return Row(
            children: [
              Expanded(child: header),
              tabs,
            ],
          );
        },
      ),
    );
  }
}

class _TrackerSummary extends StatelessWidget {
  const _TrackerSummary({
    required this.dueAmount,
    required this.paidAmount,
    required this.dueCount,
    required this.paidCount,
  });

  final double dueAmount;
  final double paidAmount;
  final int dueCount;
  final int paidCount;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth > 800
            ? (constraints.maxWidth - 24) / 3
            : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _SummaryCard(
              width: cardWidth,
              icon: Icons.schedule_rounded,
              label: 'Outstanding',
              value: _money(dueAmount),
              caption: '$dueCount awaiting settlement',
              color: const Color(0xFFE08B32),
            ),
            _SummaryCard(
              width: cardWidth,
              icon: Icons.verified_rounded,
              label: 'Paid',
              value: _money(paidAmount),
              caption: '$paidCount completed payments',
              color: const Color(0xFF16945B),
            ),
            _SummaryCard(
              width: cardWidth,
              icon: Icons.receipt_long_outlined,
              label: 'Total tracked',
              value: _money(dueAmount + paidAmount),
              caption: '${dueCount + paidCount} payment records',
              color: const Color(0xFF3377B8),
            ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    required this.color,
  });

  final double width;
  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFDCE8E3)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF657970),
                    fontSize: 12,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  caption,
                  style: const TextStyle(
                    color: Color(0xFF87968F),
                    fontSize: 10,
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

class _DateFilters extends StatelessWidget {
  const _DateFilters({
    required this.fromDate,
    required this.toDate,
    required this.onPickFrom,
    required this.onPickTo,
    required this.onClear,
  });

  final DateTime? fromDate;
  final DateTime? toDate;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final hasFilter = fromDate != null || toDate != null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFDCE8E3)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final controls = [
            _DateButton(
              label: 'From date',
              value: fromDate == null
                  ? 'Start of records'
                  : _dFmt.format(fromDate!),
              onPressed: onPickFrom,
            ),
            _DateButton(
              label: 'To date',
              value: toDate == null
                  ? 'Today and beyond'
                  : _dFmt.format(toDate!),
              onPressed: onPickTo,
            ),
          ];
          return Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F4EE),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.filter_alt_outlined,
                  color: Color(0xFF277B5E),
                ),
              ),
              const SizedBox(width: 12),
              const SizedBox(
                width: 150,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Date range',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Filter payment records',
                      style: TextStyle(color: Color(0xFF788B83), fontSize: 10),
                    ),
                  ],
                ),
              ),
              ...controls.map(
                (control) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: control,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: hasFilter
                    ? IconButton.filledTonal(
                        key: const ValueKey('clear'),
                        onPressed: onClear,
                        tooltip: 'Clear date filter',
                        icon: const Icon(Icons.close_rounded),
                      )
                    : const SizedBox(key: ValueKey('empty'), width: 48),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onPressed,
  });

  final String label;
  final String value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF6FAF8),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFD9E6E1)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              size: 19,
              color: Color(0xFF2A7D60),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 8,
                      letterSpacing: .7,
                      color: Color(0xFF7D8F87),
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.expand_more_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

class _PaymentList extends StatelessWidget {
  const _PaymentList({
    super.key,
    required this.items,
    required this.onMarkPaid,
    required this.due,
    required this.animation,
    required this.hasDateFilter,
    required this.onClearDates,
  });

  final List<FinanceTransactionModel> items;
  final Future<void> Function(FinanceTransactionModel) onMarkPaid;
  final bool due;
  final Animation<double> animation;
  final bool hasDateFilter;
  final VoidCallback onClearDates;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return _EmptyPayments(
        due: due,
        hasDateFilter: hasDateFilter,
        onClearDates: onClearDates,
      );
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFDCE8E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      due ? 'Outstanding payments' : 'Payment history',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      due
                          ? 'Review and settle payments awaiting completion'
                          : 'Completed settlements in the selected period',
                      style: const TextStyle(
                        color: Color(0xFF788B83),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color:
                      (due ? const Color(0xFFE08B32) : const Color(0xFF17945B))
                          .withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${items.length} ${items.length == 1 ? 'record' : 'records'}',
                  style: TextStyle(
                    color: due
                        ? const Color(0xFFC06B17)
                        : const Color(0xFF13764A),
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(items.length, (index) {
            final begin = math.min(index * .045, .55);
            final curved = CurvedAnimation(
              parent: animation,
              curve: Interval(begin, 1, curve: Curves.easeOutCubic),
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, .12),
                  end: Offset.zero,
                ).animate(curved),
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: index == items.length - 1 ? 0 : 9,
                  ),
                  child: _PaymentRow(
                    transaction: items[index],
                    due: due,
                    onMarkPaid: onMarkPaid,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatefulWidget {
  const _PaymentRow({
    required this.transaction,
    required this.due,
    required this.onMarkPaid,
  });

  final FinanceTransactionModel transaction;
  final bool due;
  final Future<void> Function(FinanceTransactionModel) onMarkPaid;

  @override
  State<_PaymentRow> createState() => _PaymentRowState();
}

class _PaymentRowState extends State<_PaymentRow> {
  bool _hovered = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final transaction = widget.transaction;
    final accent = widget.due
        ? const Color(0xFFE08B32)
        : const Color(0xFF17945B);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(14),
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: _hovered ? const Color(0xFFF7FBF9) : const Color(0xFFFBFDFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered ? const Color(0xFFAED1C1) : const Color(0xFFE1EAE6),
          ),
          boxShadow: _hovered
              ? const [
                  BoxShadow(
                    color: Color(0x12206C52),
                    blurRadius: 14,
                    offset: Offset(0, 5),
                  ),
                ]
              : const [],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .11),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                widget.due
                    ? Icons.schedule_rounded
                    : Icons.check_circle_outline_rounded,
                color: accent,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.concernName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 7,
                    runSpacing: 4,
                    children: [
                      _TinyTag(
                        icon: transaction.isIncoming
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        label: transaction.isIncoming ? 'Incoming' : 'Outgoing',
                        color: transaction.isIncoming
                            ? const Color(0xFF17945B)
                            : const Color(0xFFD65A5A),
                      ),
                      _TinyTag(
                        icon: Icons.category_outlined,
                        label: transaction.category,
                        color: const Color(0xFF51718E),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TRANSACTION DATE', style: _metaLabel),
                  const SizedBox(height: 3),
                  Text(
                    _dFmt.format(transaction.createdAt),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (transaction.transactionId.isNotEmpty)
                    Text(
                      transaction.transactionId,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF84958E),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('AMOUNT', style: _metaLabel),
                  const SizedBox(height: 3),
                  Text(
                    _money(transaction.amount),
                    style: TextStyle(
                      color: transaction.isIncoming
                          ? const Color(0xFF15945B)
                          : const Color(0xFFD64F58),
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            if (widget.due)
              SizedBox(
                width: 116,
                child: FilledButton.icon(
                  onPressed: _saving
                      ? null
                      : () async {
                          setState(() => _saving = true);
                          try {
                            await widget.onMarkPaid(transaction);
                          } finally {
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF287D60),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.done_rounded, size: 17),
                  label: Text(_saving ? 'Saving' : 'Mark paid'),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F6ED),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      color: Color(0xFF15945B),
                      size: 16,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Paid',
                      style: TextStyle(
                        color: Color(0xFF13764A),
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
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

class _TinyTag extends StatelessWidget {
  const _TinyTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPayments extends StatefulWidget {
  const _EmptyPayments({
    required this.due,
    required this.hasDateFilter,
    required this.onClearDates,
  });

  final bool due;
  final bool hasDateFilter;
  final VoidCallback onClearDates;

  @override
  State<_EmptyPayments> createState() => _EmptyPaymentsState();
}

class _EmptyPaymentsState extends State<_EmptyPayments>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
      lowerBound: 0,
      upperBound: 1,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.due
        ? const Color(0xFFE08B32)
        : const Color(0xFF17945B);
    return Container(
      constraints: const BoxConstraints(minHeight: 330),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFDCE8E3)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) => Transform.scale(
                scale: .96 + _pulse.value * .05,
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .09 + _pulse.value * .04),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.due ? Icons.task_alt_rounded : Icons.history_rounded,
                    size: 39,
                    color: accent,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.due
                  ? 'Everything is settled'
                  : 'No completed payments yet',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              widget.hasDateFilter
                  ? 'No ${widget.due ? 'due' : 'paid'} payments match the selected date range.'
                  : widget.due
                  ? 'There are no outstanding payments requiring attention.'
                  : 'Completed payments will appear here as they are settled.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF71857C), fontSize: 12),
            ),
            if (widget.hasDateFilter) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: widget.onClearDates,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: const Text('Clear date filter'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF287D60),
                  side: const BorderSide(color: Color(0xFFA8CDBC)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrackerError extends StatelessWidget {
  const _TrackerError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 50,
            color: Color(0xFFD65A5A),
          ),
          const SizedBox(height: 12),
          const Text(
            'Payment records could not be loaded.',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

const _metaLabel = TextStyle(
  fontSize: 8,
  letterSpacing: .7,
  color: Color(0xFF7E9088),
  fontWeight: FontWeight.w600,
);

String _money(double value) => 'PKR ${_moneyFmt.format(value)}';

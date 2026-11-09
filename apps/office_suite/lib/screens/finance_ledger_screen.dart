import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:office_suite/models/finance_transaction_model.dart';
import 'package:office_suite/services/finance_service.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/hr_payroll_service.dart';
import 'package:office_suite/services/user_management_service.dart'
    show isOfficeStaffRole, userRolesFromDoc;
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/utils/payroll_attendance_backend.dart';
import 'package:office_suite/utils/payroll_attendance_metrics.dart';
import 'package:office_suite/utils/salary_calculation.dart';

// ─── Color palette ────────────────────────────────────────────────────────────
const _kInColor = Color(0xFF059669); // income green
const _kOutColor = Color(0xFFDC2626); // expense red
const _kCardBg = Color(0xFF176149); // Office Suite finance green

final _fmt = NumberFormat('#,##0', 'en_US');
final _dateFmt = DateFormat('d MMM yyyy');

// ─── Main Screen ──────────────────────────────────────────────────────────────

class FinanceLedgerScreen extends StatefulWidget {
  const FinanceLedgerScreen({super.key});

  @override
  State<FinanceLedgerScreen> createState() => _FinanceLedgerScreenState();
}

class _FinanceLedgerScreenState extends State<FinanceLedgerScreen>
    with TickerProviderStateMixin {
  final _svc = FinanceService();
  final _payrollSvc = HrPayrollService();
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;

  // Filters
  String _typeFilter = 'all'; // 'all' | 'incoming' | 'outgoing'
  String? _categoryFilter;
  DateTime _month = DateTime.now();
  bool _canEditSalaryPaymentStatus = false;

  String get _monthKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
    _loadSalaryPaymentPermission();
  }

  Future<void> _loadSalaryPaymentPermission() async {
    final uid = AuthService().currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    final user = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    if (!mounted) return;
    final roles = userRolesFromDoc(user.data());
    setState(() {
      _canEditSalaryPaymentStatus =
          roles.contains('cto') || roles.contains('superadmin');
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────
          _LedgerHeader(
            entrance: _entranceController,
            ambient: _ambientController,
            month: _month,
            onMonthChanged: (m) => setState(() {
              _month = m;
              _categoryFilter = null;
            }),
            onAdd: _openAddDialog,
          ),

          // ── Filter chips ─────────────────────────────────────────────
          _FilterBar(
            typeFilter: _typeFilter,
            categoryFilter: _categoryFilter,
            onTypeChanged: (t) => setState(() {
              _typeFilter = t;
              _categoryFilter = null;
            }),
            onCategoryChanged: (c) => setState(() => _categoryFilter = c),
          ),

          // ── Transactions list ─────────────────────────────────────────
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _svc.getByMonth(_month),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            color: AppColors.error,
                            size: 28,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Unable to load finance records.',
                            style: AppText.h3.copyWith(color: AppColors.error),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Please check your internet and try again.',
                            style: AppText.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => setState(() {}),
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 10),
                        Text('Loading finance records...'),
                      ],
                    ),
                  );
                }
                final monthStart = DateTime(_month.year, _month.month, 1);
                final monthEnd = DateTime(
                  _month.year,
                  _month.month + 1,
                  0,
                  23,
                  59,
                  59,
                );
                final financeDocs = (snap.data?.docs ?? [])
                    .map(FinanceTransactionModel.fromFirestore)
                    .where(
                      (t) =>
                          !t.createdAt.isBefore(monthStart) &&
                          !t.createdAt.isAfter(monthEnd),
                    )
                    .toList();

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _payrollSvc.streamSalaryLogsForMonth(_monthKey),
                  builder: (context, salarySnap) {
                    if (salarySnap.hasError) {
                      return _FinanceLedgerBody(
                        entries: _filteredEntries(
                          financeDocs
                              .map((txn) => _LedgerEntry.transaction(txn))
                              .toList(),
                        ),
                        month: _month,
                        animation: _ambientController,
                        onAdd: _openAddDialog,
                        onEdit: _openEditDialog,
                        onDelete: _confirmDelete,
                        onMarkPaid: _markPaid,
                        canEditSalaryPaymentStatus: _canEditSalaryPaymentStatus,
                        onSalaryPaymentStatusChanged:
                            _updateSalaryPaymentStatus,
                        payrollWarning:
                            'Salary records could not load right now.',
                      );
                    }
                    if (salarySnap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 10),
                            Text('Loading salary records...'),
                          ],
                        ),
                      );
                    }
                    return StreamBuilder<
                      List<QueryDocumentSnapshot<Map<String, dynamic>>>
                    >(
                      stream: _payrollSvc.streamOfficeStaffUsers(),
                      builder: (context, usersSnap) {
                        if (usersSnap.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 10),
                                Text('Loading active employees...'),
                              ],
                            ),
                          );
                        }
                        return StreamBuilder<
                          List<QueryDocumentSnapshot<Map<String, dynamic>>>
                        >(
                          stream: _payrollSvc.streamAttendanceRecordsForRange(
                            start: monthStart,
                            end: monthEnd,
                          ),
                          builder: (context, attendanceSnap) {
                            if (attendanceSnap.connectionState ==
                                    ConnectionState.waiting &&
                                !attendanceSnap.hasData) {
                              return const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(),
                                    SizedBox(height: 10),
                                    Text('Syncing attendance records...'),
                                  ],
                                ),
                              );
                            }
                            return StreamBuilder<
                              QuerySnapshot<Map<String, dynamic>>
                            >(
                              stream: _payrollSvc.streamOfficeTiming(),
                              builder: (context, timingSnap) {
                                if (timingSnap.connectionState ==
                                        ConnectionState.waiting &&
                                    !timingSnap.hasData) {
                                  return const Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircularProgressIndicator(),
                                        SizedBox(height: 10),
                                        Text('Loading office timing rules...'),
                                      ],
                                    ),
                                  );
                                }

                                final salaryEntries =
                                    _activeEmployeeSalaryEntries(
                                      usersSnap.data ?? const [],
                                      salarySnap.data?.docs ?? const [],
                                      attendanceSnap.data ??
                                          const <
                                            QueryDocumentSnapshot<
                                              Map<String, dynamic>
                                            >
                                          >[],
                                      timingSnap.data?.docs ?? const [],
                                    );
                                final entries = _filteredEntries([
                                  ...financeDocs.map(
                                    (txn) => _LedgerEntry.transaction(txn),
                                  ),
                                  ...salaryEntries,
                                ]);
                                final warnings = [
                                  if (usersSnap.hasError)
                                    'Employee names could not load; showing saved salary IDs.',
                                  if (attendanceSnap.hasError)
                                    'Attendance could not sync; salary rows may be missing deductions.',
                                  if (timingSnap.hasError)
                                    'Office timing rules could not load; fallback timing is being used.',
                                ];
                                return _FinanceLedgerBody(
                                  entries: entries,
                                  month: _month,
                                  animation: _ambientController,
                                  onAdd: _openAddDialog,
                                  onEdit: _openEditDialog,
                                  onDelete: _confirmDelete,
                                  onMarkPaid: _markPaid,
                                  canEditSalaryPaymentStatus:
                                      _canEditSalaryPaymentStatus,
                                  onSalaryPaymentStatusChanged:
                                      _updateSalaryPaymentStatus,
                                  payrollWarning: warnings.isEmpty
                                      ? null
                                      : warnings.join(' '),
                                );
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddDialog,
        backgroundColor: _kCardBg,
        foregroundColor: Colors.white,
        elevation: 8,
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Transaction',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Future<void> _openAddDialog() async {
    await showDialog(
      context: context,
      builder: (_) => _TransactionDialog(svc: _svc, existing: null),
    );
  }

  Future<void> _openEditDialog(FinanceTransactionModel txn) async {
    await showDialog(
      context: context,
      builder: (_) => _TransactionDialog(svc: _svc, existing: txn),
    );
  }

  Future<void> _confirmDelete(FinanceTransactionModel txn) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text('Delete ${txn.transactionId}? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _svc.deleteTransaction(txn.id);
    }
  }

  Future<void> _markPaid(FinanceTransactionModel txn) async {
    await _svc.updateTransaction(txn.id, {
      'paymentStatus': FinancePaymentStatus.paid,
      'paidAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Transaction marked as Paid'),
        backgroundColor: _kInColor,
      ),
    );
  }

  Future<void> _updateSalaryPaymentStatus(
    _LedgerEntry entry,
    String paymentStatus,
  ) async {
    if (!_canEditSalaryPaymentStatus || !entry.isPayroll) return;
    await _payrollSvc.updateSalaryPaymentStatus(
      docId: entry.payrollLogId!,
      userId: entry.payrollUserId!,
      monthKey: _monthKey,
      paymentStatus: paymentStatus,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Salary payment marked $paymentStatus')),
    );
  }

  List<_LedgerEntry> _filteredEntries(List<_LedgerEntry> entries) {
    var filtered = entries.toList()
      ..sort((a, b) => b.txn.createdAt.compareTo(a.txn.createdAt));
    if (_typeFilter != 'all') {
      filtered = filtered
          .where((entry) => entry.txn.type == _typeFilter)
          .toList();
    }
    if (_categoryFilter != null) {
      filtered = filtered
          .where((entry) => entry.txn.category == _categoryFilter)
          .toList();
    }
    return filtered;
  }

  List<_LedgerEntry> _activeEmployeeSalaryEntries(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> userDocs,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> salaryDocs,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> attendanceDocs,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> timingDocs,
  ) {
    final logByUserId = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    final userIdByAlias = <String, String>{};
    final userIds = <String>{for (final doc in userDocs) doc.id};
    for (final userDoc in userDocs) {
      for (final alias in payrollUserAttendanceAliases(
        userDoc.id,
        userDoc.data(),
      )) {
        userIdByAlias[alias] = userDoc.id;
      }
    }
    for (final doc in salaryDocs) {
      final userId = (doc.data()['userId'] ?? '').toString().trim();
      if (userId.isEmpty) continue;
      logByUserId[userIdByAlias[userId] ?? userId] = doc;
    }
    final attendanceByUser = groupPayrollAttendanceByUser(
      attendanceDocs: attendanceDocs,
      users: userDocs,
    );
    final timingByRole = <String, Map<String, dynamic>>{
      for (final doc in timingDocs) _financeRoleKey(doc.id): doc.data(),
    };

    final entries = <_LedgerEntry>[];
    final usedLogIds = <String>{};

    for (final userDoc in userDocs) {
      final user = userDoc.data();
      final isActive = user['isActive'] as bool? ?? true;
      if (!isActive) continue;

      final salaryLog = logByUserId[userDoc.id];
      if (salaryLog != null) usedLogIds.add(salaryLog.id);

      final entry = _employeeSalaryToLedgerEntry(
        userId: userDoc.id,
        user: user,
        salaryLog: salaryLog,
        attendance: attendanceByUser[userDoc.id] ?? const [],
        roleTiming:
            timingByRole[_financeRoleKey((user['role'] ?? '').toString())] ??
            const {},
      );
      if (entry != null) entries.add(entry);
    }

    // Keep saved salary rows even if a related user profile is missing from the
    // active staff stream, so no already-recorded payroll row disappears.
    for (final salaryLog in salaryDocs) {
      if (usedLogIds.contains(salaryLog.id)) continue;
      final userId = (salaryLog.data()['userId'] ?? '').toString().trim();
      final logRole = (salaryLog.data()['role'] ?? '').toString().trim();
      if (logRole.isNotEmpty && !isOfficeStaffRole(logRole)) {
        continue;
      }
      if (logRole.isEmpty && userId.isNotEmpty && !userIds.contains(userId)) {
        // If role is missing, keep backward-compatible behavior and show only if the
        // user can be resolved from the current staff stream.
        continue;
      }
      final entry = _employeeSalaryToLedgerEntry(
        userId: userId.isEmpty ? salaryLog.id : userId,
        user: null,
        salaryLog: salaryLog,
        attendance: const [],
        roleTiming: const {},
      );
      if (entry != null) entries.add(entry);
    }

    return entries;
  }

  _LedgerEntry? _employeeSalaryToLedgerEntry({
    required String userId,
    required Map<String, dynamic>? user,
    QueryDocumentSnapshot<Map<String, dynamic>>? salaryLog,
    required List<Map<String, dynamic>> attendance,
    required Map<String, dynamic> roleTiming,
  }) {
    final log = salaryLog?.data() ?? const <String, dynamic>{};
    final userData = user ?? const <String, dynamic>{};
    final attendanceMetrics = calculatePayrollAttendanceMetrics(
      month: _month,
      user: userData,
      attendance: attendance,
      roleTiming: roleTiming,
      parseNum: _num,
    );
    final payroll = resolvePayrollAmounts(
      user: userData,
      log: log,
      month: _month,
      lateCount: attendanceMetrics.late,
      absentCount: attendanceMetrics.absent,
      recordedBreakFine: attendanceMetrics.recordedBreakFine,
      parseNum: _num,
    );
    final amount = payroll.netPay <= 0 ? 0.0 : payroll.netPay;
    if (payroll.salary <= 0 && payroll.commission <= 0 && amount <= 0) {
      return null;
    }

    final name = _employeeDisplayName(user, userId);
    final role = ((user?['role'] ?? log['role'] ?? '') as Object).toString();
    final updatedAt =
        _asDate(log['updatedAt']) ??
        DateTime(_month.year, _month.month + 1, 0, 17);
    final sourceName = salaryLog == null ? 'Employee Profiles' : 'Salary Logs';
    final remarks = [
      'Auto payroll salary for $_monthKey',
      if (salaryLog == null) 'Live from employee profile base salary',
      if (role.trim().isNotEmpty) 'Department: ${_financeRoleLabel(role)}',
      'Attendance P${attendanceMetrics.present} A${attendanceMetrics.absent} L${attendanceMetrics.late} Leave${attendanceMetrics.leave}',
      'Base PKR ${_fmt.format(payroll.salary)}',
      if (payroll.commission > 0)
        'Commission PKR ${_fmt.format(payroll.commission)}',
      if (payroll.lateFine > 0)
        'Late fine PKR ${_fmt.format(payroll.lateFine)}',
      if (payroll.breakFine > 0)
        'Break fine PKR ${_fmt.format(payroll.breakFine)}',
      if (payroll.leaveFine > 0)
        'Leave fine PKR ${_fmt.format(payroll.leaveFine)}',
      if (payroll.absentDeduction > 0)
        'Absent deduction PKR ${_fmt.format(payroll.absentDeduction)}',
      if (payroll.tamperedDataFine > 0)
        'Tampered data fine PKR ${_fmt.format(payroll.tamperedDataFine)}',
      if (payroll.incomeTax > 0)
        'FBR income tax PKR ${_fmt.format(payroll.incomeTax)}',
    ].join(' • ');

    return _LedgerEntry.salary(
      FinanceTransactionModel(
        id: 'salary-${salaryLog?.id ?? '${userId}_$_monthKey'}',
        transactionId:
            'SAL-${_monthKey.replaceAll('-', '')}-${userId.isEmpty ? salaryLog?.id ?? 'employee' : userId}',
        type: FinanceTxType.outgoing,
        category: FinanceCategory.salaries,
        concernName: 'Employee Salary — $name',
        amount: amount,
        remarks: remarks,
        createdAt: updatedAt,
        createdBy: salaryLog == null ? 'employee_profiles' : 'salary_logs',
        createdByName: sourceName,
        paymentStatus: log['paymentStatus'] == FinancePaymentStatus.paid
            ? FinancePaymentStatus.paid
            : FinancePaymentStatus.due,
        paidAt: _asDate(log['paidAt']),
      ),
      payrollLogId: salaryLog?.id ?? '${userId}_$_monthKey',
      payrollUserId: userId,
    );
  }
}

class _LedgerEntry {
  const _LedgerEntry._({
    required this.txn,
    required this.isPayroll,
    this.payrollLogId,
    this.payrollUserId,
  });

  factory _LedgerEntry.transaction(FinanceTransactionModel txn) =>
      _LedgerEntry._(txn: txn, isPayroll: false);

  factory _LedgerEntry.salary(
    FinanceTransactionModel txn, {
    required String payrollLogId,
    required String payrollUserId,
  }) => _LedgerEntry._(
    txn: txn,
    isPayroll: true,
    payrollLogId: payrollLogId,
    payrollUserId: payrollUserId,
  );

  final FinanceTransactionModel txn;
  final bool isPayroll;
  final String? payrollLogId;
  final String? payrollUserId;
}

class _FinanceLedgerBody extends StatelessWidget {
  const _FinanceLedgerBody({
    required this.entries,
    required this.month,
    required this.animation,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onMarkPaid,
    required this.canEditSalaryPaymentStatus,
    required this.onSalaryPaymentStatusChanged,
    this.payrollWarning,
  });

  final List<_LedgerEntry> entries;
  final DateTime month;
  final Animation<double> animation;
  final VoidCallback onAdd;
  final void Function(FinanceTransactionModel txn) onEdit;
  final void Function(FinanceTransactionModel txn) onDelete;
  final void Function(FinanceTransactionModel txn) onMarkPaid;
  final bool canEditSalaryPaymentStatus;
  final void Function(_LedgerEntry entry, String paymentStatus)
  onSalaryPaymentStatusChanged;
  final String? payrollWarning;

  @override
  Widget build(BuildContext context) {
    final totalIn = entries
        .where((entry) => entry.txn.isIncoming)
        .fold<double>(0, (total, entry) => total + entry.txn.amount);
    final totalOut = entries
        .where((entry) => !entry.txn.isIncoming)
        .fold<double>(0, (total, entry) => total + entry.txn.amount);

    return Column(
      children: [
        _SummaryBar(totalIn: totalIn, totalOut: totalOut),
        if (payrollWarning != null)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: adaptivePagePadding(context),
            ),
            child: _InlineLedgerWarning(message: payrollWarning!),
          ),
        Expanded(
          child: entries.isEmpty
              ? _EmptyState(onAdd: onAdd, month: month, animation: animation)
              : ListView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: adaptivePagePadding(context),
                    vertical: 12,
                  ),
                  itemCount: entries.length,
                  itemBuilder: (context, i) {
                    final entry = entries[i];
                    return _TxnCard(
                      txn: entry.txn,
                      isPayroll: entry.isPayroll,
                      canEditSalaryPaymentStatus: canEditSalaryPaymentStatus,
                      readOnly: entry.isPayroll,
                      sourceLabel: entry.isPayroll
                          ? 'Auto from Salary Logs'
                          : null,
                      onEdit: () => onEdit(entry.txn),
                      onDelete: () => onDelete(entry.txn),
                      onMarkPaid: () => onMarkPaid(entry.txn),
                      onSalaryPaymentStatusChanged: (status) =>
                          onSalaryPaymentStatusChanged(entry, status),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _InlineLedgerWarning extends StatelessWidget {
  const _InlineLedgerWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: .26)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: AppText.bodySmall)),
        ],
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _LedgerHeader extends StatelessWidget {
  const _LedgerHeader({
    required this.entrance,
    required this.ambient,
    required this.month,
    required this.onMonthChanged,
    required this.onAdd,
  });
  final Animation<double> entrance;
  final Animation<double> ambient;
  final DateTime month;
  final void Function(DateTime) onMonthChanged;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([entrance, ambient]),
      builder: (context, _) => Transform.translate(
        offset: Offset(
          0,
          16 * (1 - Curves.easeOutCubic.transform(entrance.value)),
        ),
        child: Opacity(
          opacity: entrance.value,
          child: Container(
            height: 150,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF0B4033),
                  Color(0xFF176149),
                  Color(0xFF388A69),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -70 + (ambient.value * 22),
                  top: -125 + (ambient.value * 14),
                  child: const _LedgerRing(size: 270),
                ),
                Positioned(
                  right: 280 - (ambient.value * 16),
                  bottom: -115 + (ambient.value * 12),
                  child: const _LedgerRing(size: 190),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: adaptivePagePadding(context),
                    vertical: 24,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .13),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .2),
                          ),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Finance Ledger',
                              style: AppText.h2.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'A clear monthly view of every income and expense.',
                              style: AppText.bodySmall.copyWith(
                                color: Colors.white.withValues(alpha: .74),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'REAL-TIME FINANCIAL RECORDS',
                                style: TextStyle(
                                  color: Color(0xFFB9F6D6),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .7,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .12),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left_rounded),
                              color: _kCardBg,
                              onPressed: () => onMonthChanged(
                                DateTime(month.year, month.month - 1),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'REPORTING MONTH',
                                    style: TextStyle(
                                      color: AppColors.textHint,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: .6,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat('MMMM yyyy').format(month),
                                    style: AppText.body.copyWith(
                                      color: _kCardBg,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right_rounded),
                              color: _kCardBg,
                              onPressed: () => onMonthChanged(
                                DateTime(month.year, month.month + 1),
                              ),
                            ),
                          ],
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
}

class _LedgerRing extends StatelessWidget {
  const _LedgerRing({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: .07),
          width: 2,
        ),
      ),
    );
  }
}

// ─── Filter Bar ───────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.typeFilter,
    required this.categoryFilter,
    required this.onTypeChanged,
    required this.onCategoryChanged,
  });
  final String typeFilter;
  final String? categoryFilter;
  final void Function(String) onTypeChanged;
  final void Function(String?) onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    final categories = typeFilter == FinanceTxType.incoming
        ? [...FinanceCategory.allIncoming, FinanceCategory.invoicePayment]
        : typeFilter == FinanceTxType.outgoing
        ? FinanceCategory.allOutgoing
        : [
            ...FinanceCategory.allIncoming,
            FinanceCategory.invoicePayment,
            ...FinanceCategory.allOutgoing,
          ];

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final allChips = <Widget>[
            _FilterChip(
              'All',
              null,
              typeFilter == 'all',
              () => onTypeChanged('all'),
              null,
            ),
            _FilterChip(
              'Incoming',
              Icons.arrow_downward,
              typeFilter == 'incoming',
              () => onTypeChanged('incoming'),
              _kInColor,
            ),
            _FilterChip(
              'Outgoing',
              Icons.arrow_upward,
              typeFilter == 'outgoing',
              () => onTypeChanged('outgoing'),
              _kOutColor,
            ),
            ...categories.map(
              (c) => _FilterChip(
                c,
                null,
                categoryFilter == c,
                () => onCategoryChanged(categoryFilter == c ? null : c),
                null,
              ),
            ),
          ];

          return ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: Wrap(
              alignment: WrapAlignment.start,
              spacing: 6,
              runSpacing: 6,
              children: allChips,
            ),
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip(
    this.label,
    this.icon,
    this.selected,
    this.onTap,
    this.color,
  );
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? activeColor : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 12,
                color: selected ? activeColor : AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: AppText.label.copyWith(
                color: selected ? activeColor : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Summary Bar ─────────────────────────────────────────────────────────────

class _SummaryBar extends StatelessWidget {
  const _SummaryBar({required this.totalIn, required this.totalOut});
  final double totalIn, totalOut;

  @override
  Widget build(BuildContext context) {
    final net = totalIn - totalOut;
    return Container(
      color: AppColors.background,
      padding: EdgeInsets.fromLTRB(
        adaptivePagePadding(context),
        14,
        adaptivePagePadding(context),
        8,
      ),
      child: Row(
        children: [
          Expanded(
            child: _SumChip(
              label: 'Total Income',
              amount: totalIn,
              color: _kInColor,
              icon: Icons.south_west_rounded,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _SumChip(
              label: 'Total Expenses',
              amount: totalOut,
              color: _kOutColor,
              icon: Icons.north_east_rounded,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _SumChip(
              label: 'Net Balance',
              amount: net,
              color: net >= 0 ? _kInColor : _kOutColor,
              icon: Icons.account_balance_outlined,
              showSign: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _SumChip extends StatelessWidget {
  const _SumChip({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    this.showSign = false,
  });
  final String label;
  final double amount;
  final Color color;
  final IconData icon;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDDE8E2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF123F32).withValues(alpha: .06),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.label),
              const SizedBox(height: 3),
              Text(
                '${showSign && amount >= 0 ? '+' : ''}PKR ${_fmt.format(amount)}',
                style: AppText.h3.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Transaction Card ─────────────────────────────────────────────────────────

class _TxnCard extends StatelessWidget {
  const _TxnCard({
    required this.txn,
    required this.onEdit,
    required this.onDelete,
    required this.onMarkPaid,
    required this.onSalaryPaymentStatusChanged,
    this.readOnly = false,
    this.isPayroll = false,
    this.canEditSalaryPaymentStatus = false,
    this.sourceLabel,
  });
  final FinanceTransactionModel txn;
  final VoidCallback onEdit, onDelete, onMarkPaid;
  final void Function(String paymentStatus) onSalaryPaymentStatusChanged;
  final bool readOnly;
  final bool isPayroll;
  final bool canEditSalaryPaymentStatus;
  final String? sourceLabel;

  Color get _typeColor => txn.isIncoming ? _kInColor : _kOutColor;
  IconData get _categoryIcon {
    switch (txn.category) {
      case FinanceCategory.projectShare:
        return Icons.handshake_outlined;
      case FinanceCategory.vettingService:
        return Icons.fact_check_outlined;
      case FinanceCategory.subscription:
        return Icons.card_membership_outlined;
      case FinanceCategory.salaries:
        return Icons.payments_outlined;
      case FinanceCategory.salesCommission:
        return Icons.emoji_events_outlined;
      case FinanceCategory.transport:
        return Icons.directions_car_outlined;
      case FinanceCategory.accessories:
        return Icons.build_outlined;
      case FinanceCategory.maintenance:
        return Icons.settings_outlined;
      case FinanceCategory.vehicle:
        return Icons.car_repair_outlined;
      case FinanceCategory.rent:
        return Icons.home_work_outlined;
      case FinanceCategory.equipment:
        return Icons.precision_manufacturing_outlined;
      case FinanceCategory.miscellaneous:
        return Icons.more_horiz_outlined;
      default:
        return Icons.attach_money;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Icon
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _typeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_categoryIcon, color: _typeColor, size: 20),
            ),
            const SizedBox(width: 12),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          txn.concernName.isNotEmpty
                              ? txn.concernName
                              : txn.category,
                          style: AppText.body.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${isPayroll
                            ? ''
                            : txn.isIncoming
                            ? '+ '
                            : '− '}'
                        'PKR ${_fmt.format(txn.amount)}',
                        style: AppText.h3.copyWith(
                          color: _typeColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _SmallChip(txn.category, _typeColor),
                      const SizedBox(width: 8),
                      _SmallChip(
                        txn.paymentStatus == FinancePaymentStatus.paid
                            ? 'Paid'
                            : 'Pending',
                        txn.paymentStatus == FinancePaymentStatus.due
                            ? AppColors.warning
                            : _kInColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        txn.transactionId,
                        style: AppText.label.copyWith(
                          color: AppColors.textHint,
                          fontSize: 10,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _dateFmt.format(txn.createdAt),
                        style: AppText.label,
                      ),
                    ],
                  ),
                  if (txn.remarks.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      txn.remarks,
                      style: AppText.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (txn.createdByName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      sourceLabel ?? 'Added by ${txn.createdByName}',
                      style: AppText.label.copyWith(
                        color: AppColors.textHint,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 4),

            // Actions
            if (isPayroll && canEditSalaryPaymentStatus)
              PopupMenuButton<String>(
                tooltip: 'Edit salary payment status',
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: _kCardBg,
                ),
                onSelected: onSalaryPaymentStatusChanged,
                itemBuilder: (_) => [
                  if (txn.paymentStatus != FinancePaymentStatus.paid)
                    const PopupMenuItem(
                      value: FinancePaymentStatus.paid,
                      child: Text('Mark as Paid'),
                    ),
                  if (txn.paymentStatus == FinancePaymentStatus.paid)
                    const PopupMenuItem(
                      value: FinancePaymentStatus.due,
                      child: Text('Mark as Pending'),
                    ),
                ],
              )
            else if (readOnly)
              Tooltip(
                message: 'Managed from Salary Logs',
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _kCardBg.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 17,
                    color: _kCardBg,
                  ),
                ),
              )
            else if (txn.invoiceId.isEmpty)
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert,
                  size: 18,
                  color: AppColors.textHint,
                ),
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                  if (v == 'mark_paid') onMarkPaid();
                },
                itemBuilder: (_) => [
                  if (txn.paymentStatus == FinancePaymentStatus.due)
                    const PopupMenuItem(
                      value: 'mark_paid',
                      child: Text('Mark as Paid'),
                    ),
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _SmallChip extends StatelessWidget {
  const _SmallChip(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: AppText.label.copyWith(color: color, fontSize: 10),
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.onAdd,
    required this.month,
    required this.animation,
  });
  final VoidCallback onAdd;
  final DateTime month;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.symmetric(horizontal: 42, vertical: 38),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFDDE8E2)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF123F32).withValues(alpha: .07),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: Offset(0, -4 * animation.value),
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE4F5EC), Color(0xFFF4FAF7)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFCDE7D9)),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    size: 35,
                    color: _kCardBg,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Your ledger is ready',
                style: AppText.h2.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 7),
              Text(
                'No transactions were recorded in '
                '${DateFormat('MMMM yyyy').format(month)}.',
                style: AppText.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 5),
              Text(
                'Add the first entry to begin tracking this month.',
                style: AppText.bodySmall.copyWith(color: AppColors.textHint),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Add first transaction',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _kCardBg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Add / Edit Dialog ────────────────────────────────────────────────────────

class _TransactionDialog extends StatefulWidget {
  const _TransactionDialog({required this.svc, required this.existing});
  final FinanceService svc;
  final FinanceTransactionModel? existing;

  @override
  State<_TransactionDialog> createState() => _TransactionDialogState();
}

class _TransactionDialogState extends State<_TransactionDialog> {
  late String _type;
  late String? _category;
  final _concernCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  bool _saving = false;

  // Commission-specific state
  String? _selectedEmployeeUid;
  Map<String, dynamic>? _selectedEmployeeData;
  List<Map<String, dynamic>> _commissionEmployees = [];
  bool _loadingEmployees = false;

  bool get _isEdit => widget.existing != null;
  bool get _isCommission => _category == FinanceCategory.salesCommission;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? FinanceTxType.incoming;
    _category = e?.category;
    if (_category != null) {
      final validCats = _type == FinanceTxType.incoming
          ? FinanceCategory.allIncoming
          : FinanceCategory.allOutgoing;
      if (!validCats.contains(_category)) _category = null;
    }
    _concernCtrl.text = e?.concernName ?? '';
    _amountCtrl.text = e != null && e.amount > 0
        ? e.amount.toStringAsFixed(0)
        : '';
    _remarksCtrl.text = e?.remarks ?? '';
  }

  @override
  void dispose() {
    _concernCtrl.dispose();
    _amountCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCommissionEmployees() async {
    if (_commissionEmployees.isNotEmpty) return;
    setState(() => _loadingEmployees = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('isActive', isEqualTo: true)
          .get();
      final eligible = snap.docs
          .map((d) => <String, dynamic>{'uid': d.id, ...d.data()})
          .where(
            (d) => FinanceCategory.isCommissionRole(d['role'] as String? ?? ''),
          )
          .toList();
      if (mounted) setState(() => _commissionEmployees = eligible);
    } finally {
      if (mounted) setState(() => _loadingEmployees = false);
    }
  }

  void _onCategoryChanged(String? v) {
    setState(() {
      _category = v;
      _selectedEmployeeUid = null;
      _selectedEmployeeData = null;
      _amountCtrl.clear();
    });
    if (v == FinanceCategory.salesCommission) {
      _loadCommissionEmployees();
    }
  }

  void _onEmployeeSelected(String? uid) {
    if (uid == null) return;
    final emp = _commissionEmployees.firstWhere(
      (e) => e['uid'] == uid,
      orElse: () => {},
    );
    setState(() {
      _selectedEmployeeUid = uid;
      _selectedEmployeeData = emp;
      _concernCtrl.text = emp['name'] as String? ?? '';
      // Pre-fill amount from commission rate if set
      final rate = (emp['commissionRate'] as num?)?.toDouble() ?? 0;
      final type = emp['commissionType'] as String? ?? 'percentage';
      if (rate > 0) {
        if (type == 'fixed') {
          _amountCtrl.text = rate.toStringAsFixed(0);
        }
        // percentage can't be auto-filled without order value
      }
    });
  }

  List<String> get _categories => _type == FinanceTxType.incoming
      ? FinanceCategory.allIncoming
      : FinanceCategory.allOutgoing;

  Future<void> _submit() async {
    if (_category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category.')),
      );
      return;
    }
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter a valid amount.')));
      return;
    }

    setState(() => _saving = true);

    try {
      // Fetch current user display name
      final uid = AuthService().currentUser?.uid ?? '';
      String userName = '';
      if (uid.isNotEmpty) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        userName = userDoc.data()?['name'] as String? ?? '';
      }

      if (_isEdit) {
        await widget.svc.updateTransaction(widget.existing!.id, {
          'type': _type,
          'category': _category,
          'concernName': _concernCtrl.text.trim(),
          'amount': amount,
          'remarks': _remarksCtrl.text.trim(),
        });
      } else {
        await widget.svc.addTransaction(
          type: _type,
          category: _category!,
          concernName: _concernCtrl.text.trim(),
          amount: amount,
          remarks: _remarksCtrl.text.trim(),
          createdBy: uid,
          createdByName: userName,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _kCardBg.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      color: _kCardBg,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _isEdit ? 'Edit Transaction' : 'New Transaction',
                    style: AppText.h3,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(height: 20),

              // Type toggle
              _Label('Transaction Type'),
              const SizedBox(height: 8),
              Row(
                children: [
                  _TypeToggle(
                    label: 'Incoming',
                    icon: Icons.arrow_downward,
                    color: _kInColor,
                    selected: _type == FinanceTxType.incoming,
                    onTap: () => setState(() {
                      _type = FinanceTxType.incoming;
                      _category = null;
                    }),
                  ),
                  const SizedBox(width: 10),
                  _TypeToggle(
                    label: 'Outgoing',
                    icon: Icons.arrow_upward,
                    color: _kOutColor,
                    selected: _type == FinanceTxType.outgoing,
                    onTap: () => setState(() {
                      _type = FinanceTxType.outgoing;
                      _category = null;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Category
              _Label('Category'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _category,
                hint: const Text('Select category'),
                decoration: _inputDeco('Category', Icons.category_outlined),
                items: _categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: _onCategoryChanged,
              ),
              const SizedBox(height: 14),

              // ── Sales Commission: employee picker ─────────────────────
              if (_isCommission) ...[
                _Label('Select Employee'),
                const SizedBox(height: 8),
                _loadingEmployees
                    ? const Center(child: CircularProgressIndicator())
                    : DropdownButtonFormField<String>(
                        initialValue: _selectedEmployeeUid,
                        hint: const Text('Choose Sales Manager / FSE / MAG'),
                        decoration: _inputDeco(
                          'Employee',
                          Icons.badge_outlined,
                        ),
                        items: _commissionEmployees.map((e) {
                          final name = e['name'] as String? ?? '';
                          final empId = e['employeeId'] as String? ?? '';
                          final role = e['role'] as String? ?? '';
                          final rate =
                              (e['commissionRate'] as num?)?.toDouble() ?? 0;
                          final ctype =
                              e['commissionType'] as String? ?? 'percentage';
                          final rateStr = rate == 0
                              ? 'No rate set'
                              : ctype == 'percentage'
                              ? '${rate.toStringAsFixed(1)}%'
                              : 'PKR ${NumberFormat('#,##0').format(rate)}';
                          return DropdownMenuItem(
                            value: e['uid'] as String,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$name ($empId)',
                                  style: AppText.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '$role  •  Commission: $rateStr',
                                  style: AppText.label,
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: _onEmployeeSelected,
                      ),
                const SizedBox(height: 14),
                // Show commission info if employee selected
                if (_selectedEmployeeData != null) ...[
                  _CommissionInfoBanner(data: _selectedEmployeeData!),
                  const SizedBox(height: 14),
                ],
              ],

              // Concern Name (hidden for commission — auto-filled)
              if (!_isCommission) ...[
                _Label('Concern Name'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _concernCtrl,
                  decoration: _inputDeco(
                    _type == FinanceTxType.incoming
                        ? 'Fabricator / Client / Source name'
                        : 'Vendor / Recipient name',
                    Icons.person_outline,
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Amount
              _Label('Amount (PKR)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _inputDeco('0.00', Icons.payments_outlined),
              ),
              const SizedBox(height: 14),

              // Remarks
              _Label('Remarks (optional)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _remarksCtrl,
                maxLines: 2,
                decoration: _inputDeco(
                  'Notes, reference number, etc.',
                  Icons.notes_outlined,
                ),
              ),
              const SizedBox(height: 20),

              // Submit
              FilledButton.icon(
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _saving
                      ? 'Saving…'
                      : _isEdit
                      ? 'Update Transaction'
                      : 'Save Transaction',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _kCardBg,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, size: 18),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  );
}

// ─── Commission Info Banner (inside Add dialog) ───────────────────────────────

class _CommissionInfoBanner extends StatelessWidget {
  const _CommissionInfoBanner({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final name = data['name'] as String? ?? '';
    final role = data['role'] as String? ?? '';
    final rate = (data['commissionRate'] as num?)?.toDouble() ?? 0.0;
    final ctype = data['commissionType'] as String? ?? 'percentage';
    final isPerc = ctype == 'percentage';
    final rateStr = rate == 0
        ? 'Not configured'
        : isPerc
        ? '${rate.toStringAsFixed(1)}% of order value'
        : 'PKR ${NumberFormat('#,##0').format(rate)} (fixed)';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.emoji_events_outlined,
                size: 14,
                color: Color(0xFFF59E0B),
              ),
              const SizedBox(width: 6),
              Text(
                'Commission for $name',
                style: AppText.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Role: $role', style: AppText.label),
          Text('Configured rate: $rateStr', style: AppText.label),
          if (rate == 0)
            Text(
              'Set commission rate in employee profile (HR access).',
              style: AppText.label.copyWith(
                color: AppColors.error,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }
}

double _num(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse((value ?? '').toString()) ?? 0;
}

DateTime? _asDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

String _employeeDisplayName(Map<String, dynamic>? user, String fallbackId) {
  if (user != null) {
    for (final key in const [
      'fullName',
      'employeeName',
      'name',
      'displayName',
    ]) {
      final value = (user[key] ?? '').toString().trim();
      if (value.isNotEmpty) return value;
    }
  }
  return fallbackId.trim().isEmpty ? 'Employee' : fallbackId.trim();
}

String _financeRoleLabel(String role) {
  final clean = role.trim();
  if (clean.isEmpty) return '';
  final spaced = clean
      .replaceAllMapped(
        RegExp(r'([a-z])([A-Z])'),
        (match) => '${match.group(1)} ${match.group(2)}',
      )
      .replaceAll(RegExp(r'[_-]+'), ' ');
  return spaced
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .map(
        (part) => part.length <= 3
            ? part.toUpperCase()
            : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
      )
      .join(' ');
}

String _financeRoleKey(String role) {
  final key = role.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
  switch (key) {
    case 'mag':
    case 'magmanager':
    case 'marketanalysisgrowth':
      return 'mag';
    case 'sales':
    case 'salesmanager':
      return 'sales';
    case 'fse':
    case 'fieldsalesexecutive':
      return 'fse';
    case 'qc':
      return 'qc';
    case 'vetting':
    case 'vettingofficer':
      return 'vetting';
    case 'cx':
      return 'cx';
    case 'hr':
    case 'humanresources':
      return 'hr';
    case 'finance':
    case 'financeaccounts':
      return 'finance';
    case 'technologydevelopment':
    case 'technologydeveloper':
      return 'technologydevelopment';
    case 'admin':
    case 'superadmin':
    case 'cto':
    case 'chieftechnologyofficer':
    case 'operationsmanager':
      return 'admin';
    default:
      return key.isEmpty ? 'general' : key;
  }
}

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.1) : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? color : AppColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? color : AppColors.textHint,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppText.body.copyWith(
                  color: selected ? color : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.label.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

// ─── Finance Summary Widget (reusable) ───────────────────────────────────────
// Embed in Super Admin & Finance dashboards.

class FinanceSummaryWidget extends StatefulWidget {
  const FinanceSummaryWidget({super.key, this.onViewAll, this.monthOverride});

  final VoidCallback? onViewAll;
  final DateTime? monthOverride;

  @override
  State<FinanceSummaryWidget> createState() => _FinanceSummaryWidgetState();
}

class _FinanceSummaryWidgetState extends State<FinanceSummaryWidget> {
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    final initial = widget.monthOverride ?? DateTime.now();
    _selectedMonth = DateTime(initial.year, initial.month, 1);
  }

  @override
  void didUpdateWidget(covariant FinanceSummaryWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.monthOverride != oldWidget.monthOverride &&
        widget.monthOverride != null) {
      final forced = widget.monthOverride!;
      _selectedMonth = DateTime(forced.year, forced.month, 1);
    }
  }

  void _changeMonth(int delta) {
    if (widget.monthOverride != null) return;
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
        1,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final month = widget.monthOverride ?? _selectedMonth;
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('finance_transactions')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
          .snapshots(),
      builder: (context, snap) {
        final txns = (snap.data?.docs ?? [])
            .map(FinanceTransactionModel.fromFirestore)
            .toList();

        final totalIn = txns
            .where((t) => t.isIncoming)
            .fold<double>(0, (a, t) => a + t.amount);
        final totalOut = txns
            .where((t) => !t.isIncoming)
            .fold<double>(0, (a, t) => a + t.amount);
        final net = totalIn - totalOut;

        // Category breakdown
        final catMap = <String, double>{};
        for (final t in txns) {
          catMap[t.category] = (catMap[t.category] ?? 0) + t.amount;
        }
        final sortedCats = catMap.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Header ───────────────────────────────────────────
                LayoutBuilder(
                  builder: (context, box) {
                    final compact = box.maxWidth < 760;
                    final leading = Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: _kCardBg.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 16,
                            color: _kCardBg,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text('Finance', style: AppText.h3)),
                      ],
                    );
                    final picker = _SummaryMonthPicker(
                      month: month,
                      locked: widget.monthOverride != null,
                      onPrev: () => _changeMonth(-1),
                      onNext: () => _changeMonth(1),
                    );
                    final viewLedgerButton = widget.onViewAll == null
                        ? const SizedBox.shrink()
                        : TextButton(
                            onPressed: widget.onViewAll,
                            child: const Text('View Ledger'),
                          );

                    if (compact) {
                      return Column(
                        children: [
                          leading,
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              picker,
                              const Spacer(),
                              if (widget.onViewAll != null) viewLedgerButton,
                            ],
                          ),
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(child: leading),
                        const SizedBox(width: 8),
                        picker,
                        if (widget.onViewAll != null) ...[
                          const SizedBox(width: 8),
                          viewLedgerButton,
                        ],
                      ],
                    );
                  },
                ),
                const Divider(height: 20),

                // ── Three KPI chips ──────────────────────────────────
                LayoutBuilder(
                  builder: (ctx, box) {
                    final compact = box.maxWidth < 520;
                    final chips = [
                      _FinKpiChip(
                        label: 'Income',
                        amount: totalIn,
                        color: _kInColor,
                        icon: Icons.south,
                      ),
                      _FinKpiChip(
                        label: 'Expense',
                        amount: totalOut,
                        color: _kOutColor,
                        icon: Icons.north,
                      ),
                      _FinKpiChip(
                        label: 'Net Balance',
                        amount: net,
                        color: net >= 0 ? _kInColor : _kOutColor,
                        icon: net >= 0
                            ? Icons.trending_up
                            : Icons.trending_down,
                        showSign: true,
                      ),
                    ];
                    if (compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: chips
                            .map(
                              (c) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: c,
                              ),
                            )
                            .toList(),
                      );
                    }
                    return Row(
                      children: chips
                          .asMap()
                          .entries
                          .map(
                            (entry) => Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: entry.key == chips.length - 1 ? 0 : 8,
                                ),
                                child: entry.value,
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),

                // ── Progress bar income vs expense ───────────────────
                if (totalIn > 0 || totalOut > 0) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Text('Income vs Expense', style: AppText.label),
                  const SizedBox(height: 8),
                  _IncomeExpenseBar(totalIn: totalIn, totalOut: totalOut),
                ],

                // ── Top categories ───────────────────────────────────
                if (sortedCats.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Top Categories', style: AppText.label),
                  const SizedBox(height: 10),
                  ...sortedCats.take(5).map((e) {
                    final isIn =
                        e.key == FinanceCategory.invoicePayment ||
                        FinanceCategory.allIncoming.contains(e.key);
                    final maxAmt = sortedCats.first.value;
                    return _CategoryRow(
                      category: e.key,
                      amount: e.value,
                      maxAmount: maxAmt,
                      color: isIn ? _kInColor : _kOutColor,
                    );
                  }),
                ],

                if (txns.isEmpty) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'No transactions in ${DateFormat('MMMM yyyy').format(month)}.',
                      style: AppText.bodySmall,
                    ),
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

class _SummaryMonthPicker extends StatelessWidget {
  const _SummaryMonthPicker({
    required this.month,
    required this.locked,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime month;
  final bool locked;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(20),
        color: AppColors.surface,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: locked ? null : onPrev,
            icon: const Icon(Icons.chevron_left_rounded, size: 18),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 26, height: 26),
            splashRadius: 16,
            padding: EdgeInsets.zero,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              DateFormat('MMMM yyyy').format(month),
              style: AppText.label.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            onPressed: locked ? null : onNext,
            icon: const Icon(Icons.chevron_right_rounded, size: 18),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 26, height: 26),
            splashRadius: 16,
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _FinKpiChip extends StatelessWidget {
  const _FinKpiChip({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    this.showSign = false,
  });
  final String label;
  final double amount;
  final Color color;
  final IconData icon;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    final prefix = showSign ? (amount >= 0 ? '+' : '') : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Text(label, style: AppText.label),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$prefix PKR ${_fmt.format(amount)}',
            style: AppText.body.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomeExpenseBar extends StatelessWidget {
  const _IncomeExpenseBar({required this.totalIn, required this.totalOut});
  final double totalIn, totalOut;

  @override
  Widget build(BuildContext context) {
    final total = totalIn + totalOut;
    final inPct = total == 0 ? 0.0 : totalIn / total;
    final outPct = 1.0 - inPct;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 16,
            child: Row(
              children: [
                Flexible(
                  flex: (inPct * 1000).round().clamp(1, 999),
                  child: Container(color: _kInColor),
                ),
                Flexible(
                  flex: (outPct * 1000).round().clamp(1, 999),
                  child: Container(color: _kOutColor),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _BarLegend(
              'Income',
              _kInColor,
              '${(inPct * 100).toStringAsFixed(0)}%',
            ),
            const SizedBox(width: 16),
            _BarLegend(
              'Expense',
              _kOutColor,
              '${(outPct * 100).toStringAsFixed(0)}%',
            ),
          ],
        ),
      ],
    );
  }
}

class _BarLegend extends StatelessWidget {
  const _BarLegend(this.label, this.color, this.pct);
  final String label, pct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text('$label $pct', style: AppText.label),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.amount,
    required this.maxAmount,
    required this.color,
  });
  final String category;
  final double amount, maxAmount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = maxAmount == 0 ? 0.0 : amount / maxAmount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              category,
              style: AppText.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                backgroundColor: color.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'PKR ${_fmt.format(amount)}',
            style: AppText.label.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
